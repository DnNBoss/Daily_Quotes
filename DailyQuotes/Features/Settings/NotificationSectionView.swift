//
//  NotificationSectionView.swift
//  DailyQuotes
//
//  Created by Dmitry Kozlov on 8.12.26.
//

import SwiftUI

struct NotificationSectionView: View {
    @Environment(AppSettings.self) private var settings
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase
    
    @State private var isDenied: Bool = false
    
    var body: some View {
        @Bindable var settings = settings
        Section {
            Toggle("Daily reminders", isOn: $settings.notificationEnabled)
                .disabled(isDenied)
            
            if isDenied, let url = NotificationService.settingsURL {
                Button("Open settings") {
                    openURL(url)
                }
            }
        } header: {
            Text("Notifications")
        } footer: {
            if isDenied {
                Text("Notifications are disabled in iOS settings.")
            } else {
                Text("Get reminders when a new quote arrives according to your schedule.")
            }
        }
        .task {
            await checkPermission()
        }
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            Task {
                await checkPermission()
            }
        }
        .onChange(of: settings.notificationEnabled) { _, enabled in
            Task {
                if enabled {
                    let granted = await NotificationService.requestPermission()
                    if !granted {
                        settings.notificationEnabled = false
                        isDenied = await NotificationService.isDenied()
                        return
                    }
                }
                await NotificationService.sync(
                    enabled: enabled,
                    schedule: settings.schedule,
                    locale: settings.language.locate
                )
            }
        }
    }
    
    private func checkPermission() async {
        isDenied = await NotificationService.isDenied()
        if isDenied {
            settings.notificationEnabled = false
        }
    }
}

#Preview {
    Form {
        NotificationSectionView()
            .environment(PreviewData.settings)
    }
}
