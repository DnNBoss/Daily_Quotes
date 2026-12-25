//
//  QuoteDetailView.swift
//  DailyQuotes
//
//  Created by Дмитрий Козлов on 24.10.26.
//

import SwiftUI
import Translation

struct QuoteDetailView: View {
    @Environment(FavoritesService.self) private var favoritesService
    @Environment(AppSettings.self) private var settings
    @Environment(\.dismiss) private var dismiss
    
    @State private var translator = QuoteTranslator(includeCategories: true)
    @State private var showingTranslation = false
    @State private var showingDeleteConfirm = false
    
    let quote: Quote
    
    private var activeTranslation: TranslatedQuote? {
        translator.activeTranslation(for: quote, language: settings.language)
    }
    
    private var hasTranslation: Bool {
        translator.translation(for: quote, language: settings.language) != nil
    }
    
    private var isWaitingForTranslation: Bool {
        translator.isWaiting(for: quote, language: settings.language)
    }
    
    private var displayedCategories: [String] {
        activeTranslation?.categories ?? quote.categories
    }
    
    private var shareText: String {
        translator.shareText(for: quote, language: settings.language) ?? quote.shareText
    }
    
    var body: some View {
        List {
            Section {
                if isWaitingForTranslation {
                    ProgressView()
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 24)
                } else {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("«\(activeTranslation?.text ?? quote.text)»")
                            .font(.system(.title2, design: .serif, weight: .medium))
                            .contentTransition(.opacity)
                        
                        Text("- \(activeTranslation?.author ?? quote.author)")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .contentTransition(.opacity)
                    }
                    .padding(.vertical, 8)
                    .transition(.opacity)
                }
            }
            .animation(.easeInOut(duration: 0.25), value: isWaitingForTranslation)
            
            Section("Details") {
                LabeledContent("Date added:") {
                    Text(quote.addedAt, format: .dateTime.day().month(.wide).year())
                }
                
                LabeledContent("Time:") {
                    Text(quote.addedAt, format: .dateTime.hour().minute())
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    if displayedCategories.isEmpty {
                        LabeledContent("Categories:") {
                            Text("None")
                        }
                    } else {
                        Text("Categories:")
                        Text(displayedCategories.map(\.capitalized).formatted())
                            .foregroundStyle(.secondary)
                    }
                }
            }
            
            Section("Actions") {
                if hasTranslation {
                    Button {
                        withAnimation(.easeInOut(duration: 0.25)) {
                            translator.showingOriginal.toggle()
                        }
                    } label: {
                        Label(
                            translator.showingOriginal ? "Show translation" : "Show original",
                            systemImage: translator.showingOriginal ? "globe" : "arrow.uturn.backward"
                        )
                    }
                    .sensoryFeedback(.selection, trigger: translator.showingOriginal)
                }
                
                Button {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    showingTranslation = true
                } label: {
                    Label("Translate", systemImage: "translate")
                }
                
                ShareLink(
                    item: shareText,
                    preview: SharePreview("Quote of the day", image: Image("ShareIcon"))
                )
                .disabled(isWaitingForTranslation)
                .simultaneousGesture(TapGesture().onEnded {
                    guard !isWaitingForTranslation else { return }
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                })
                
                Button(role: .destructive) {
                    showingDeleteConfirm = true
                } label: {
                    Label("Remove from favorites", systemImage: "heart.slash")
                }
                .foregroundStyle(.red)
            }
        }
        .confirmationDialog(
            "Remove from favorites?",
            isPresented: $showingDeleteConfirm,
            titleVisibility: .visible
        ) {
            Button("Remove", role: .destructive) {
                dismiss()
                favoritesService.delete(quote)
            }
        }
        .sensoryFeedback(.warning, trigger: showingDeleteConfirm) { _, isPresented in
            isPresented
        }
        .translationPresentation(isPresented: $showingTranslation, text: quote.text)
        .quoteTranslation(translator, quote: quote, language: settings.language)
        .navigationTitle("Quote")
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    NavigationStack {
        QuoteDetailView(quote: .sample)
            .environment(PreviewData.favoritesService)
            .environment(PreviewData.settings)
    }
}
