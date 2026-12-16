//
//  TranslatedQuote.swift
//  DailyQuotes
//
//  Created by Dmitry Kozlov on 14.12.26.
//

import Foundation

struct TranslatedQuote: Equatable {
    let text: String
    let author: String
    var categories: [String] = []
    
    var shareText: String {
        "«\(text)» - \(author)"
    }
}
