//
//  FavoritesListView.swift
//  DailyQuotes
//
//  Created by Дмитрий Козлов on 16.10.26.
//

import SwiftData
import SwiftUI

struct FavoritesListView: View {
    @Environment(FavoritesService.self) private var favoritesService
    @Environment(AppSettings.self) private var settings
    @Query private var quotes: [Quote]
    
    @State private var translator = QuoteListTranslator()
    @State private var deleteTrigger = false
    
    private let searchText: String
    
    private var isWaitingForTranslation: Bool {
        translator.isWaiting(for: quotes, language: settings.language)
    }
    
    private var filteredQuotes: [Quote] {
        guard !searchText.isEmpty else { return quotes }
        
        return quotes.filter { quote in
            if quote.text.localizedStandardContains(searchText)
                || quote.author.localizedStandardContains(searchText) {
                return true
            }
            
            if let translated = translator.translation(for: quote, language: settings.language) {
                return translated.text.localizedStandardContains(searchText)
                || translated.author.localizedStandardContains(searchText)
            }
            return false
        }
    }
    
    var body: some View {
        Group {
            if isWaitingForTranslation {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List {
                    ForEach(filteredQuotes) { quote in
                        NavigationLink(value: quote) {
                            FavoriteRowView(quote: quote, translation: translator.translation(for: quote, language: settings.language)
                            )
                        }
                    }
                    .onDelete(perform: removeItems)
                }
                .overlay {
                    if filteredQuotes.isEmpty {
                        if searchText.isEmpty {
                            ContentUnavailableView(
                                "No favorites yet",
                                systemImage: "heart",
                                description: Text("Add quotes to your favorites list...")
                            )
                        } else {
                            ContentUnavailableView.search(text: searchText)
                        }
                    }
                }
                .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.25), value: isWaitingForTranslation)
        .quoteListTranslation(translator, quotes: quotes, language: settings.language)
        .sensoryFeedback(.impact(weight: .medium), trigger: deleteTrigger)
    }
    
    init(searchText: String, sort: [SortDescriptor<Quote>]) {
        self.searchText = searchText
        _quotes = Query(sort: sort)
    }
    
    private func removeItems(at offsets: IndexSet) {
        for offset in offsets {
            let quote = filteredQuotes[offset]
            translator.remove(quote.persistentModelID)
            favoritesService.delete(quote)
        }
        deleteTrigger.toggle()
    }
}

#Preview {
    NavigationStack {
        FavoritesListView(
            searchText: "",
            sort: [SortDescriptor(\.addedAt, order: .forward)]
        )
        .navigationDestination(for: Quote.self) {
            QuoteDetailView(quote: $0)
        }
    }
    .modelContainer(PreviewData.container)
    .environment(PreviewData.favoritesService)
    .environment(PreviewData.settings)
}
