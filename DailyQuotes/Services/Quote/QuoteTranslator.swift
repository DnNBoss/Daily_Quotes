//
//  QuoteTranslator.swift
//  DailyQuotes
//
//  Created by Dmitry Kozlov on 16.12.26.
//

import SwiftUI
import Translation

@MainActor
@Observable
public final class QuoteTranslator {
    var showingOriginal = false
    
    private let includeCategories: Bool
    private(set) var config: TranslationSession.Configuration?
    private var state: State = .idle
    private var pendingRequest: Request?
    
    private struct Request: Equatable, Sendable {
        let text: String
        let author: String
        let categories: [String]
        let language: AppLanguage
    }
    
    private enum State: Equatable {
        case idle
        case translated(Request, TranslatedQuote)
        case failed(Request)
    }
    
    init(includeCategories: Bool = false) {
        self.includeCategories = includeCategories
    }
    
    func translation(for quote: Quote?, language: AppLanguage) -> TranslatedQuote? {
        guard
            let quote,
            case .translated(let request, let result) = state,
            request.text == quote.text,
            request.language == language
        else { return nil }
        
        return result
    }
    
    func activeTranslation(for quote: Quote?, language: AppLanguage) -> TranslatedQuote? {
        showingOriginal ? nil : translation(for: quote, language: language)
    }
    
    func isWaiting(for quote: Quote?, language: AppLanguage) -> Bool {
        guard
            let quote,
            language.translationTarget != nil
        else { return false }
        
        switch state {
        case .translated(let request, _),
                .failed(let request):
            return request.text != quote.text || request.language != language
        case .idle:
            return true
        }
    }
    
    func shareText(for quote: Quote?, language: AppLanguage) -> String? {
        guard
            let quote,
            !isWaiting(for: quote, language: language)
        else { return nil }
        
        return activeTranslation(for: quote, language: language)?.shareText ?? quote.shareText
    }
    
    func trigger(for quote: Quote?, language: AppLanguage, isPaused: Bool = false) {
        guard !isPaused else { return }
        
        guard
            let quote,
            let target = language.translationTarget
        else {
            showingOriginal = false
            config = nil
            pendingRequest = nil
            return
        }
        
        let request = Request(
            text: quote.text,
            author: quote.author,
            categories: includeCategories ? quote.categories : [],
            language: language
        )
        
        if case .translated(let existing, _) = state, existing == request {
            return
        }
        
        showingOriginal = false
        pendingRequest = request
        
        if config?.target == target {
            config?.invalidate()
        } else {
            config = TranslationSession.Configuration(
                source: .init(identifier: "en"),
                target: target
            )
        }
    }
    
    nonisolated func translate(using session: TranslationSession) async {
        let request = await MainActor.run { pendingRequest }
        guard let request else { return }
        
        let inputs = [request.text, request.author] + request.categories
        
        do {
            let responses = try await session.translations(from: inputs.map { .init(sourceText: $0) } )
            
            guard responses.count == inputs.count else {
                await MainActor.run {
                    guard pendingRequest == request else { return }
                    state = .failed(request)
                }
                return
            }
            
            let translated = TranslatedQuote(
                text: responses[0].targetText,
                author: responses[1].targetText,
                categories: responses.dropFirst(2).map(\.targetText)
            )
            
            await MainActor.run {
                guard pendingRequest == request else { return }
                state = .translated(request, translated)
            }
        } catch is CancellationError {
            return
        } catch {
            await MainActor.run {
                guard pendingRequest == request else { return }
                state = .failed(request)
            }
        }
    }
}

private struct QuoteTranslationModifier: ViewModifier {
    let translator: QuoteTranslator
    let quote: Quote?
    let language: AppLanguage
    let isPaused: Bool
    
    func body(content: Content) -> some View {
        content
            .translationTask(translator.config) { session in
                await translator.translate(using: session)
            }
            .onChange(of: quote?.text, initial: true) {
                translator.trigger(for: quote, language: language, isPaused: isPaused)
            }
            .onChange(of: language) {
                translator.trigger(for: quote, language: language, isPaused: isPaused)
            }
            .onChange(of: isPaused) { _, paused in
                guard !paused else { return }
                translator.trigger(for: quote, language: language)
            }
    }
}

extension View {
    func quoteTranslation(
        _ translator: QuoteTranslator,
        quote: Quote?,
        language: AppLanguage,
        isPaused: Bool = false
    ) -> some View {
        modifier(
            QuoteTranslationModifier(
                translator: translator,
                quote: quote,
                language: language,
                isPaused: isPaused
            )
        )
    }
}
