//
//  QuoteSchedule.swift
//  DailyQuotes
//
//  Created by Dmitry Kozlov on 20.11.26.
//

import Foundation

struct QuoteSchedule: Equatable, Codable {
    struct Entry: Equatable, Codable {
        var minutes: Int
        var isEnabled: Bool
    }
    
    var morning = Entry(minutes: 8 * 60, isEnabled: true)
    var afternoon = Entry(minutes: 13 * 60, isEnabled: true)
    var evening = Entry(minutes: 19 * 60, isEnabled: true)
    
    var enabledCount: Int {
        [morning, afternoon, evening].filter(\.isEnabled).count
    }
    
    var activeEntries: [(period: TimeOfDay, minutes: Int)] {
        let all: [(TimeOfDay, Entry)] = [
            (.morning, morning),
            (.afternoon, afternoon),
            (.evening, evening),
        ]
        
        let enabled = all.filter { $0.1.isEnabled }
        let source = enabled.isEmpty ? all : enabled
        
        return source
            .map { (period: $0.0, minutes: $0.1.minutes) }
            .sorted { $0.minutes < $1.minutes }
    }
}
