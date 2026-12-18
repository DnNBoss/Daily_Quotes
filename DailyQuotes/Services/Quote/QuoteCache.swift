//
//  QuoteCache.swift
//  DailyQuotes
//
//  Created by Dmitry Kozlov on 6.11.26.
//

import Foundation

struct QuoteCache {
    private struct Entry: Codable {
        let text: String
        let author: String
        let categories: [String]
        let savedAt: Date
    }
    
    private let defaults: UserDefaults
    private let key = "cashedQuotesBySlot"
    
    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }
    
    func load(for slot: QuoteSlot) -> Quote? {
        guard let entry = loadStorage()[slot.cacheKey] else { return nil }
        return Quote(text: entry.text, author: entry.author, categories: entry.categories)
    }
    
    func save(_ quote: Quote, for slot: QuoteSlot) {
        let cutoff = Date.now.addingTimeInterval(-2 * 86400)
        var storage = loadStorage().filter { $0.value.savedAt > cutoff }
        
        storage[slot.cacheKey] = Entry(
            text: quote.text,
            author: quote.author,
            categories: quote.categories,
            savedAt: .now
        )
        
        if let data = try? JSONEncoder().encode(storage) {
            defaults.set(data, forKey: key)
        }
    }
    
    private func loadStorage() -> [String: Entry] {
        guard
            let data = defaults.data(forKey: key),
            let storage = try? JSONDecoder().decode([String: Entry].self, from: data)
        else {
            return [:]
        }
        
        return storage
    }
}
