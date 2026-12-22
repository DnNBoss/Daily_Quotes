//
//  WidgetQuoteSnapshot.swift
//  DailyQuotes
//
//  Created by Dmitry Kozlov on 21.12.26.
//

import Foundation

struct WidgetQuoteSnapshot: Codable, Sendable, Equatable {
    let originalText: String
    let originalAuthor: String
    let categories: [String]
    let displayedText: String
    let displayedAuthor: String
    let nextQuoteAt: Date?
    var isFavorite: Bool
    let languageRawValue: String
}
