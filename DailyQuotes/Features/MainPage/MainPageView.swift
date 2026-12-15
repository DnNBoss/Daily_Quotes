//
//  MainPageView.swift
//  DailyQuotes
//
//  Created by Дмитрий Козлов on 13.09.26.
//

import SwiftData
import SwiftUI
import Translation

struct MainPageView: View {
    @Environment(FavoritesService.self) private var favoritesService
    @Environment(AppSettings.self) private var settings
    @Environment(\.scenePhase) private var scenePhase
    @Query private var favorites: [Quote]
    
    @State private var viewModel = ViewModel()
    @State private var showingErrorAlert = false
    @State private var errorMessage = ""
    @State private var showingSettings = false
    @State private var showingOriginal = false
    @State private var translationConfig: TranslationSession.Configuration?
    @State private var translationState: TranslationState = .idle
    @State private var showingTranslation = false
    
    private enum TranslationState: Equatable {
        case idle
        case translated(text: String, language: AppLanguage, TranslatedQuote)
        case failed(text: String, language: AppLanguage)
    }
    
    private var isFavorite: Bool {
        guard let quote = viewModel.currentQuote else { return false }
        return favorites.contains { $0.text == quote.text && $0.author == quote.author }
    }
    
    var body: some View {
        VStack(spacing: 0) {
            HeaderView(timeOfDay: viewModel.greetingTime, showingSettings: $showingSettings)
                .padding(.top, 8)
            
            QuoteBadgeView(timeOfDay: viewModel.badgeTime)
                .padding(.top, 32)
                .padding(.bottom, 20)
            
            quoteScrollArea
                .frame(maxHeight: .infinity)
            
            originalToggleButton
                .padding(.top, 8)
            
            ActionsView(
                shareText: shareText,
                isFavorite: isFavorite,
                onToggleFavorite: toggleFavorite,
                onTranslate: { showingTranslation = true }
            )
            .padding(.top, 16)
            
            nextQuoteLabel
                .padding(.vertical, 32)
        }
        .padding(.horizontal, 20)
        .translationPresentation(isPresented: $showingTranslation, text: viewModel.currentQuote?.text ?? "")
        .translationTask(translationConfig) { session in
            await translate(using: session)
        }
        .onChange(of: viewModel.currentQuote?.text, initial: true) {
            triggerAutoTranslation()
        }
        .onChange(of: settings.language) {
            triggerAutoTranslation()
        }
        .onChange(of: showingSettings, { _, isShowing in
            guard !isShowing else { return }
            triggerAutoTranslation()
        })
        .alert("Error!", isPresented: $showingErrorAlert) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(errorMessage)
        }
        .task(id: showingSettings) {
            guard !showingSettings else { return }
            await viewModel.keepFresh(schedule: settings.schedule)
        }
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active, !showingSettings else { return }
            Task { await viewModel.refresh(schedule: settings.schedule) }
        }
        .sheet(isPresented: $showingSettings) {
            SettingsView()
        }
    }
    
    @ViewBuilder
    private var nextQuoteLabel: some View {
        if let next = viewModel.nextQuoteAt {
            Text("Next quote at \(next, format: .dateTime.hour().minute())")
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity)
        }
    }
    
    private var quoteScrollArea: some View {
        GeometryReader { proxy in
            ScrollView {
                quoteContent
                    .frame(maxWidth: .infinity, minHeight: proxy.size.height)
            }
            .scrollIndicators(.hidden)
            .scrollBounceBehavior(.basedOnSize)
        }
    }
    
    private var currentTranslation: TranslatedQuote? {
        guard
            let quote = viewModel.currentQuote,
            case .translated(let text, let language, let result) = translationState,
            text == quote.text,
            language == settings.language
        else { return nil }
        
        return result
    }
    
    private var isWaitingForTranslation: Bool {
        guard
            let quote = viewModel.currentQuote,
            settings.language.translationTarget != nil
        else { return false }
        
        switch translationState {
        case .translated(let text, let language, _),
                .failed(let text, let language):
            return text != quote.text || language != settings.language
        case .idle:
            return true
        }
    }
    
    private var shareText: String? {
        guard
            let quote = viewModel.currentQuote,
            !isWaitingForTranslation
        else { return nil }
        
        if let translation = currentTranslation, !showingOriginal {
            return translation.shareText
        }
        return quote.shareText
    }
    
    private var originalToggleButton: some View {
        Button {
            showingOriginal.toggle()
        } label: {
            Text(showingOriginal ? "Show translation" : "Show original")
                .font(.caption)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(.ultraThinMaterial, in: .capsule)
        }
        .buttonStyle(.plain)
        .opacity(currentTranslation != nil ? 1 : 0)
        .disabled(currentTranslation == nil)
    }
    
    @ViewBuilder
    private var quoteContent: some View {
        Group {
            switch viewModel.state {
            case .idle, .loading:
                ProgressView()
                
            case .loaded(let quote):
                if isWaitingForTranslation {
                    ProgressView()
                } else {
                    QuoteCardView(
                        quote: quote,
                        translation: showingOriginal ? nil : currentTranslation
                    )
                    .transition(.opacity)
                }
                
            case .failed(let error):
                VStack(spacing: 12) {
                    Text(error.localizedDescription)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.secondary)
                    
                    Button("Reload") {
                        Task {
                            await viewModel.load()
                        }
                    }
                }
            }
        }
    }
    
    private func toggleFavorite() {
        guard let quote = viewModel.currentQuote else { return }
        do {
            try favoritesService.toggle(quote)
        } catch {
            errorMessage = error.localizedDescription
            showingErrorAlert = true
        }
    }
    
    private func triggerAutoTranslation() {
        guard !showingOriginal else { return }
        showingOriginal = false
        
        guard
            let quote = viewModel.currentQuote,
            let target = settings.language.translationTarget
        else {
            translationConfig = nil
            translationState = .idle
            return
        }
        
        if case .translated(let text, let language, _) = translationState,
            text == quote.text,
            language == settings.language
        {
            return
        }
        
        if translationConfig?.target == target {
            translationConfig?.invalidate()
        } else {
            translationConfig = TranslationSession.Configuration(
                source: .init(identifier: "en"),
                target: target
            )
        }
    }
    
    nonisolated private func translate(using session: TranslationSession) async {
        let request = await MainActor.run {
            viewModel.currentQuote.map {
                (text: $0.text, author: $0.author, language: settings.language)
            }
        }
        
        guard let request else { return }
        
        do {
            let responses = try await session.translations(from: [
                .init(sourceText: request.text),
                .init(sourceText: request.author)
            ])
            
            guard responses.count == 2 else {
                await MainActor.run {
                    guard
                        viewModel.currentQuote?.text == request.text,
                        settings.language == request.language
                    else { return }
                    
                    translationState = .failed(text: request.text, language: request.language)
                }
                return
            }
            
            let translated = TranslatedQuote(
                text: responses[0].targetText,
                author: responses[1].targetText
            )
            
            await MainActor.run {
                guard
                    viewModel.currentQuote?.text == request.text,
                    settings.language == request.language
                else { return }
                
                translationState = .translated(
                    text: request.text,
                    language: request.language,
                    translated
                )
            }
        } catch is CancellationError {
            return
        } catch {
            await MainActor.run {
                guard
                    viewModel.currentQuote?.text == request.text,
                    settings.language == request.language
                else { return }
                
                translationState = .failed(
                    text: request.text,
                    language: request.language
                )
            }
        }
    }
}

#Preview {
    MainPageView()
        .modelContainer(PreviewData.container)
        .environment(PreviewData.favoritesService)
        .environment(PreviewData.settings)
}
