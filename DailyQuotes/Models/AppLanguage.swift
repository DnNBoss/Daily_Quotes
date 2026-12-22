//
//  AppLanguage.swift
//  DailyQuotes
//
//  Created by Dmitry Kozlov on 10.12.26.
//

import Foundation

enum AppLanguage: String, CaseIterable, Identifiable {
    case system
    case en, ru, es, de, fr
    
    var id: Self { self }
    
    var locale: Locale {
        self == .system ? .autoupdatingCurrent : Locale(identifier: rawValue)
    }
    
    var nativeName: String? {
        switch self {
        case .system: nil
        case .en: "English"
        case .ru: "Русский"
        case .es: "Español"
        case .de: "Deutsch"
        case .fr: "Français"
        }
    }
    
    var translationTarget: Locale.Language? {
        let target = self == .system
        ? Locale.current.language
        : Locale.Language(identifier: rawValue)
        
        return target.languageCode?.identifier == "en" ? nil : target
    }
    
    func localized(_ resource: LocalizedStringResource) -> String {
        var copy = resource
        copy.locale = locale
        return String(localized: copy)
    }
}
