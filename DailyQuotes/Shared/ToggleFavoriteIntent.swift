//
//  ToggleFavoriteIntent.swift
//  DailyQuotes
//
//  Created by Dmitry Kozlov on 21.12.26.
//

import AppIntents
import Foundation
import SwiftData

struct ToggleFavoriteIntent: AppIntent {
    static let title: LocalizedStringResource = "Toggle Favorite"
    
    @MainActor
    func perform() async throws -> some IntentResult {
        guard let snapshot = WidgetSnapshotStore.load() else { return .result() }
        
        let container = try AppGroup.makeModelContainer()
        let context = container.mainContext
        
        let text = snapshot.originalText
        let author = snapshot.originalAuthor
        let descriptor = FetchDescriptor<Quote>(
            predicate: #Predicate { $0.text == text && $0.author == author }
        )
        
        let existing = try context.fetch(descriptor)
        let isNowFavorite: Bool
        
        if !existing.isEmpty {
            existing.forEach { context.delete($0) }
            isNowFavorite = false
        } else {
            let quote = Quote(
                text: snapshot.originalText,
                author: snapshot.originalAuthor,
                categories: snapshot.categories
            )
            context.insert(quote)
            isNowFavorite = true
        }
        
        try context.save()
        WidgetSnapshotStore.updateFavorite(isNowFavorite, text: text, author: author)
        
        return .result()
    }
}
