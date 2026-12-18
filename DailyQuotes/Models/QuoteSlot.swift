//
//  QuoteSlot.swift
//  DailyQuotes
//
//  Created by Dmitry Kozlov on 30.10.26.
//

import Foundation

struct QuoteSlot: Hashable {
    
    let period: TimeOfDay
    let cacheKey: String
    
    init(
        at date: Date = .now,
        schedule: QuoteSchedule = QuoteSchedule(),
        calendar: Calendar = .current
    ) {
        let nowMinutes = calendar.minutesSinceMidnight(of: date)
        let active = schedule.activeEntries
        let today = calendar.startOfDay(for: date)
        
        let slotDay: Date
        if let match = active.last(where: { $0.minutes <= nowMinutes }) {
            slotDay = today
            self.period = match.period
        } else {
            slotDay = calendar.date(byAdding: .day, value: -1, to: today) ?? today
            self.period = active.last?.period ?? .evening
        }
        
        let comps = calendar.dateComponents([.year, .month, .day], from: slotDay)
        self.cacheKey = "\(comps.year ?? 0)-\(comps.month ?? 0)-\(comps.day ?? 0)-\(period.rawValue)"
    }
    
    static func nextStart(
        after date: Date = .now,
        schedule: QuoteSchedule = QuoteSchedule(),
        calendar: Calendar = .current
    ) -> Date? {
        schedule.activeEntries
            .compactMap {
                calendar.nextDate(after: date, atMinutes: $0.minutes)
            }
            .min()
    }
}
