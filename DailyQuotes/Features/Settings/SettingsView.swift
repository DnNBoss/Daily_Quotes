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
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .preferredColorScheme(settings.theme.colorScheme)
        .task(id: settings.schedule) {
            guard settings.notificationEnabled else { return }
            try? await Task.sleep(for: .microseconds(300))
            guard !Task.isCancelled else { return }
            await NotificationService.sync(enabled: true, schedule: settings.schedule)
        }
    }
}

#Preview {
    SettingsView()
        .environment(PreviewData.settings)
}
