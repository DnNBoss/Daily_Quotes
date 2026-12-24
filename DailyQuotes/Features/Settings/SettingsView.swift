//
//  SettingsView.swift
//  DailyQuotes
//
//  Created by Dmitry Kozlov on 16.11.26.
//

import SwiftUI

struct SettingsView: View {
    @Environment(AppSettings.self) private var settings
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
            Form {
                ScheduleSectionView()
                NotificationSectionView()
                AppearanceSectionView()
            }
            .navigationTitle(settings.language.localized("Settings"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .preferredColorScheme(settings.theme.colorScheme)
        .environment(\.locale, settings.language.locale)
        .task(id: settings.schedule) {
            guard settings.notificationEnabled else { return }
            try? await Task.sleep(for: .microseconds(300))
            guard !Task.isCancelled else { return }
            await NotificationService.sync(
                enabled: true,
                schedule: settings.schedule,
                locale: settings.language.locale
            )
        }
        .onChange(of: settings.language) { _, language in
            guard settings.notificationEnabled else { return }
            Task {
                await NotificationService.sync(
                    enabled: true,
                    schedule: settings.schedule,
                    locale: language.locale
                )
            }
        }
    }
}

#Preview {
    SettingsView()
        .environment(PreviewData.settings)
}
