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
    
    var notificationEnabled: Bool {
        didSet {
            defaults.set(notificationEnabled, forKey: Keys.notificationEnabled)
        }
    }
    
    var language: AppLanguage {
        didSet {
            defaults.set(language.rawValue, forKey: Keys.language)
        }
    }
    
    private let defaults: UserDefaults
    
    private enum Keys {
        static let theme = "settingsTheme"
        static let schedule = "settingsSchedule"
        static let notificationEnabled = "settingsNotificationEnabled"
        static let language = "settingsLanguage"
    }
    
    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.theme = defaults.string(forKey: Keys.theme).flatMap(AppTheme.init) ?? .light
        self.schedule = Self.loadSchedule(from: defaults)
        self.notificationEnabled = defaults.bool(forKey: Keys.notificationEnabled)
        self.language = defaults.string(forKey: Keys.language).flatMap(AppLanguage.init) ?? .system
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
