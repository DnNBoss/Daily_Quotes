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
    @State private var translationConfig: TranslationSession.Configuration?
    @State private var translatedText: String?
    @State private var showingTranslation = false
    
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
            
            ActionsView(
                quote: viewModel.currentQuote,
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
            let text = await MainActor.run {
                viewModel.currentQuote?.text
            }
            
            guard let text else { return }
            
            do {
                let response = try await session.translate(text)
                await MainActor.run {
                    guard viewModel.currentQuote?.text == text else { return }
                    translatedText = response.targetText
                }
            } catch {
                
            }
        }
        .onChange(of: viewModel.currentQuote?.text, initial: true) {
            triggerAutoTranslation()
        }
        .onChange(of: settings.language) {
            triggerAutoTranslation()
        }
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
    
    @ViewBuilder
    private var quoteContent: some View {
        switch viewModel.state {
        case .idle, .loading:
            ProgressView()
            
        case .loaded(let quote):
            QuoteCardView(quote: quote, translatedText: translatedText)
            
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
        translatedText = nil
        
        guard
            viewModel.currentQuote?.text != nil,
            let target = settings.language.translationTarget
        else {
            translationConfig = nil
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
}

#Preview {
    MainPageView()
        .modelContainer(PreviewData.container)
        .environment(PreviewData.favoritesService)
        .environment(PreviewData.settings)
}
