//
//  FavoritesService.swift
//  DailyQuotes
//
//  Created by Дмитрий Козлов on 16.10.26.
//

import Foundation
import SwiftData

@Observable
final class FavoritesService {
    let context: ModelContext
    
    init(context: ModelContext) {
        self.context = context
    }
    
    func toggle(_ quote: Quote) throws {
        if let existing = try fetch(quote) {
            context.delete(existing)
        } else {
            context.insert(quote.makeCopy())
        }
    }
    
    func delete(_ quote: Quote) {
        context.delete(quote)
        WidgetSnapshotStore.updateFavorite(false, text: quote.text, author: quote.author)
    }
    
    private func fetch(_ quote: Quote) throws -> Quote? {
        let text = quote.text
        let author = quote.author
        let descriptor = FetchDescriptor<Quote>(
            predicate: #Predicate { $0.text == text && $0.author == author }
        )
        return try context.fetch(descriptor).first
    }
}
