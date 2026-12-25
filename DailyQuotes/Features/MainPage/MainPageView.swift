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
    @State private var translator = QuoteTranslator()
    @State private var showingErrorAlert = false
    @State private var errorMessage = ""
    @State private var showingSettings = false
    @State private var showingTranslation = false
    
    private var isFavorite: Bool {
        guard let quote = viewModel.currentQuote else { return false }
        return favorites.contains { $0.text == quote.text && $0.author == quote.author }
    }
    
    private var hasTranslation: Bool {
        translator.translation(for: viewModel.currentQuote, language: settings.language) != nil
    }
    
    private var isWaitingForTranslation: Bool {
        translator.isWaiting(for: viewModel.currentQuote, language: settings.language)
    }
    
    private var widgetSyncKey: String {
        let translation = translator.activeTranslation(for: viewModel.currentQuote, language: settings.language)
        return "\(viewModel.currentQuote?.text ?? "")|\(translation?.text ?? "")|\(isFavorite)|\(String(describing: viewModel.badgeTime))|\(viewModel.nextQuoteAt?.timeIntervalSince1970 ?? 0)|\(settings.language.rawValue)|\(isWaitingForTranslation)"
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
                shareText: translator.shareText(for: viewModel.currentQuote, language: settings.language),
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
        .quoteTranslation(
            translator,
            quote: viewModel.currentQuote,
            language: settings.language,
            isPaused: showingSettings)
        .alert("Error!", isPresented: $showingErrorAlert) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(errorMessage)
        }
        .sensoryFeedback(.error, trigger: showingErrorAlert) { _, isPresented in
            isPresented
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
        .onChange(of: widgetSyncKey, initial: true) {
            syncWidget()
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
    
    private var originalToggleButton: some View {
        Button {
            withAnimation(.easeInOut(duration: 0.25)) {
                translator.showingOriginal.toggle()
            }
        } label: {
            Text(translator.showingOriginal ? "Show translation" : "Show original")
                .font(.caption)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(.ultraThinMaterial, in: .capsule)
        }
        .buttonStyle(.plain)
        .opacity(hasTranslation ? 1 : 0)
        .disabled(!hasTranslation)
        .animation(.easeInOut(duration: 0.25), value: hasTranslation)
        .sensoryFeedback(.selection, trigger: translator.showingOriginal)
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
                        translation: translator.activeTranslation(for: viewModel.currentQuote, language: settings.language)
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
        .animation(.easeInOut(duration: 0.25), value: viewModel.currentQuote?.text)
        .animation(.easeInOut(duration: 0.25), value: isWaitingForTranslation)
    }
    
    private func toggleFavorite() {
        guard let quote = viewModel.currentQuote else { return }
        do {
            try favoritesService.toggle(quote)
            UIImpactFeedbackGenerator(style: !isFavorite ? .medium : .light).impactOccurred()
        } catch {
            errorMessage = error.localizedDescription
            showingErrorAlert = true
        }
    }
    
    private func syncWidget() {
        guard
            let quote = viewModel.currentQuote,
            !isWaitingForTranslation
        else { return }
        
        let translation = translator.activeTranslation(for: quote, language: settings.language)
        
        let snapshot = WidgetQuoteSnapshot(
            originalText: quote.text,
            originalAuthor: quote.author,
            categories: quote.categories,
            displayedText: translation?.text ?? quote.text,
            displayedAuthor: translation?.author ?? quote.author,
            badgeTime: viewModel.badgeTime,
            nextQuoteAt: viewModel.nextQuoteAt,
            isFavorite: isFavorite,
            languageRawValue: settings.language.rawValue
        )
        WidgetSnapshotStore.save(snapshot)
    }
}

#Preview {
    MainPageView()
        .modelContainer(PreviewData.container)
        .environment(PreviewData.favoritesService)
        .environment(PreviewData.settings)
}
