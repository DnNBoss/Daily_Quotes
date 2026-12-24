//
//  AppGroup.swift
//  DailyQuotes
//
//  Created by Dmitry Kozlov on 21.12.26.
//

import Foundation
import SwiftData

enum AppGroup {
    static let id = "group.com.dnnboss.quotes"
    
    static var defaults: UserDefaults {
        UserDefaults(suiteName: id) ?? .standard
    }
    
    static func makeModelContainer() throws -> ModelContainer {
        let config = ModelConfiguration(
            schema: Schema([Quote.self]),
            groupContainer: .identifier(id)
        )
        return try ModelContainer(for: Quote.self, configurations: config)
    }
}
