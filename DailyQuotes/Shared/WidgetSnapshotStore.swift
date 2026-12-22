//
//  WidgetSnapshotStore.swift
//  DailyQuotes
//
//  Created by Dmitry Kozlov on 21.12.26.
//

import Foundation
import WidgetKit

enum WidgetSnapshotStore {
    private static let key = "widgetCurrentQuote"
    
    static func load() -> WidgetQuoteSnapshot? {
        guard let data = AppGroup.defaults.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(WidgetQuoteSnapshot.self, from: data)
    }
    
    static func save(_ snapshot: WidgetQuoteSnapshot) {
        guard let data = try? JSONEncoder().encode(snapshot) else { return }
        AppGroup.defaults.set(data, forKey: key)
        WidgetCenter.shared.reloadAllTimelines()
    }
    
    static func updateFavorite(_ isFavorite: Bool, text: String, author: String) {
        guard
            var snapshot = load(),
            snapshot.originalText == text,
            snapshot.originalAuthor == author
        else { return }
        
        snapshot.isFavorite = isFavorite
        save(snapshot)
    }
}
