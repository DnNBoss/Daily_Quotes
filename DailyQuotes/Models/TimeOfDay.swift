//
//  TimeOfDay.swift
//  DailyQuotes
//
//  Created by Дмитрий Козлов on 17.09.26.
//

import Foundation

enum TimeOfDay: String, CaseIterable, Codable, Sendable {
    case morning, afternoon, evening, night
    
    static var current: TimeOfDay { TimeOfDay(at: .now) }
    static let sortedCases = allCases.sorted { $0.startHour < $1.startHour }

    var startHour: Int {
        switch self {
        case .morning: 5
        case .afternoon: 12
        case .evening: 18
        case .night: 23
        }
    }
    
    var minutesRange: ClosedRange<Int> {
        let nextHour = Self.sortedCases.first { $0.startHour > startHour }?.startHour ?? 24
        return startHour * 60 ... nextHour * 60 - 1
    }
    
    init(at date: Date, calendar: Calendar = .current) {
        let hour = calendar.component(.hour, from: date)
        
        self = Self.sortedCases.last { $0.startHour <= hour } ?? .night
    }
}

extension TimeOfDay {
    var title: LocalizedStringResource {
        switch self {
        case .morning: "Morning"
        case .afternoon: "Afternoon"
        case .evening: "Evening"
        case .night: "Night"
        }
    }
    
    var greeting: LocalizedStringResource {
        switch self {
        case .morning: "Good morning!"
        case .afternoon: "Good afternoon!"
        case .evening: "Good evening!"
        case .night: "Good night!"
        }
    }
    
    var quoteBadge: LocalizedStringResource {
        switch self {
        case .morning: "Morning quote"
        case .afternoon: "Afternoon quote"
        case .evening: "Evening quote"
        case .night: "Night quote"
        }
    }
    
    var symbol: String {
        switch self {
        case .morning: "sun.horizon"
        case .afternoon: "sun.max"
        case .evening: "cloud.moon"
        case .night: "moon.stars"
        }
    }
    
    var notificationTitle: LocalizedStringResource {
        switch self {
        case .morning: "Morning quote"
        case .afternoon: "Afternoon quote"
        case .evening: "Evening quote"
        case .night: "Daily quote"
        }
    }
    
    var notificationBody: LocalizedStringResource {
        switch self {
        case .morning: "Start your morning with a new quote."
        case .afternoon: "Take a pause — your afternoon quote is ready."
        case .evening: "Wind down with your evening quote."
        case .night: "A new quote is waiting for you."
        }
    }
}
