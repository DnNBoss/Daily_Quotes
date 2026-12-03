//
//  AppSettings.swift
//  DailyQuotes
//
//  Created by Dmitry Kozlov on 17.11.26.
//

import Foundation

@Observable
final class AppSettings {
    var theme: AppTheme {
        didSet {
            defaults.set(theme.rawValue, forKey: Keys.theme)
        }
    }
    
    var schedule: QuoteSchedule {
        didSet {
            saveSchedule()
        }
    }
    
    private let defaults: UserDefaults
    
    private enum Keys {
        static let theme = "settingsTheme"
        static let schedule = "settingsSchedule"
    }
    
    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.theme = defaults.string(forKey: Keys.theme).flatMap(AppTheme.init) ?? .light
        self.schedule = Self.loadSchedule(from: defaults)
    }
    
    private func saveSchedule() {
        guard let data = try? JSONEncoder().encode(schedule) else { return }
        defaults.set(data, forKey: Keys.schedule)
    }
    
    private static func loadSchedule(from defaults: UserDefaults) -> QuoteSchedule {
        guard
            let data = defaults.data(forKey: Keys.schedule),
            let schedule = try? JSONDecoder().decode(QuoteSchedule.self, from: data)
        else {
            return .init()
        }
        return schedule
    }
}
