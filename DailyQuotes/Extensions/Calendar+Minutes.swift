//
//  Calendar+Minutes.swift
//  DailyQuotes
//
//  Created by Dmitry Kozlov on 20.11.26.
//

import Foundation

extension Calendar {
    func minutesSinceMidnight(of date: Date) -> Int {
        component(.hour, from: date) * 60 + component(.minute, from: date)
    }
    
    func date(atMinutes minutes: Int, on day: Date) -> Date? {
        date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: day)
    }
    
    func nextDate(after date: Date, atMinutes minutes: Int) -> Date? {
        nextDate(
            after: date,
            matching: DateComponents(hour: minutes / 60, minute: minutes % 60, second: 0),
            matchingPolicy: .nextTime
        )
    }
}
