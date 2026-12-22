//
//  AppDependencies.swift
//  DailyQuotes
//
//  Created by Dmitry Kozlov on 26.10.26.
//

import SwiftData

@MainActor
final class AppDependencies {
    let modelContainer: ModelContainer
    let favoritesService: FavoritesService
    let settings: AppSettings
    
    init() {
        do {
            modelContainer = try AppGroup.makeModelContainer()
        } catch {
            fatalError("Failed to create ModelContainer: \(error)")
        }
        favoritesService = FavoritesService(context: modelContainer.mainContext)
        settings = AppSettings()
    }
}
