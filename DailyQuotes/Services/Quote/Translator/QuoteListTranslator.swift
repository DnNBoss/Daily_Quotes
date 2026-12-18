//
//  QuoteListTranslator.swift
//  DailyQuotes
//
//  Created by Dmitry Kozlov on 18.12.26.
//

import SwiftData
import SwiftUI
import Translation

@MainActor
@Observable
final class QuoteListTranslator {
    private(set) var config: TranslationSession.Configuration?
    
    private var translations: [PersistentIdentifier: TranslatedQuote] = [:]
    private var failedIDs: Set<PersistentIdentifier> = []
    private var currentLanguage: AppLanguage?
    private var pendingBatch: Batch?
    
    private struct Item: Sendable {
        let id: PersistentIdentifier
        let text: String
        let author: String
        let categories: [String]
    }
    
    private struct Batch: Sendable {
        let language: AppLanguage
        let items: [Item]
    }
    
    func translation(for quote: Quote, language: AppLanguage) -> TranslatedQuote? {
        guard currentLanguage == language else { return nil }
        return translations[quote.persistentModelID]
    }
    
    func isWaiting(for quotes: [Quote], language: AppLanguage) -> Bool {
        guard
            !quotes.isEmpty,
            language.translationTarget != nil
        else { return false }
        
        guard currentLanguage == language else { return true }
        
        return quotes.contains {
            let id = $0.persistentModelID
            return translations[id] == nil && !failedIDs.contains(id)
        }
    }
    
    func remove(_ id: PersistentIdentifier) {
        translations.removeValue(forKey: id)
        failedIDs.remove(id)
    }
    
    func trigger(for quotes: [Quote], language: AppLanguage) {
        if currentLanguage != language {
            currentLanguage = language
            translations.removeAll()
            failedIDs.removeAll()
        }
        
        guard let target = language.translationTarget else {
            config = nil
            pendingBatch = nil
            return
        }
        
        let missing = quotes.compactMap { quote -> Item? in
            let id = quote.persistentModelID
            guard
                translations[id] == nil,
                !failedIDs.contains(id)
            else { return nil }
            
            return Item(
                id: id,
                text: quote.text,
                author: quote.author,
                categories: quote.categories
            )
        }
        
        if missing.isEmpty { return }
        
        pendingBatch = Batch(language: language, items: missing)
        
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
        let batch = await MainActor.run { pendingBatch }
        
        guard
            let batch,
                !batch.items.isEmpty
        else { return }
        
        let uniqueStrings = Array(Set(batch.items.flatMap { [$0.text, $0.author] + $0.categories } ))
        
        do {
            let responses = try await session.translations(from: uniqueStrings.map { .init(sourceText: $0) })
            
            guard responses.count == uniqueStrings.count else {
                await markFailed(batch)
                return
            }
            
            let lookup = Dictionary(
                uniqueKeysWithValues: zip(uniqueStrings, responses.map(\.targetText))
            )
            
            let results: [(PersistentIdentifier, TranslatedQuote)] = batch.items.map { item in
                (
                    item.id,
                    TranslatedQuote(
                        text: lookup[item.text] ?? item.text,
                        author: lookup[item.author] ?? item.author,
                        categories: item.categories.map { lookup[$0] ?? $0 }
                    )
                )
            }
            
            await MainActor.run {
                guard currentLanguage == batch.language else { return }
                for (id, translated) in results {
                    translations[id] = translated
                }
            }
        } catch is CancellationError {
            return
        } catch {
            await markFailed(batch)
        }
    }
    
    private func markFailed(_ batch: Batch) {
        guard currentLanguage == batch.language else { return }
        for item in batch.items {
            failedIDs.insert(item.id)
        }
    }
}

private struct QuoteListTranslationModifier: ViewModifier {
    let translator: QuoteListTranslator
    let quotes: [Quote]
    let language: AppLanguage
    
    func body(content: Content) -> some View {
        content
            .translationTask(translator.config) { session in
                await translator.translate(using: session)
            }
            .onChange(of: quotes.map(\.persistentModelID), initial: true) {
                translator.trigger(for: quotes, language: language)
            }
            .onChange(of: language) {
                translator.trigger(for: quotes, language: language)
            }
    }
}

extension View {
    func quoteListTranslation(
        _ translator: QuoteListTranslator,
        quotes: [Quote],
        language: AppLanguage
    ) -> some View {
        modifier(
            QuoteListTranslationModifier(
                translator: translator,
                quotes: quotes,
                language: language
            )
        )
    }
}

