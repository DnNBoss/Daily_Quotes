//
//  NotificationService.swift
//  DailyQuotes
//
//  Created by Dmitry Kozlov on 8.12.26.
//

import Foundation
import UIKit
import UserNotifications

enum NotificationService {
    private static var center = UNUserNotificationCenter.current()
    
    static var settingsURL: URL? {
        URL(string: UIApplication.openNotificationSettingsURLString)
    }
    
    static func isDenied() async -> Bool {
        await center.notificationSettings().authorizationStatus == .denied
    }
    
    static func requestPermission() async -> Bool {
        let status = await center.notificationSettings().authorizationStatus
        
        switch status {
        case .authorized, .provisional, .ephemeral:
            return true
        case .notDetermined:
            return (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
        case .denied:
            return false
        @unknown default:
            return false
        }
    }
    
    static func sync(enabled: Bool, schedule: QuoteSchedule, locale: Locale) async {
        center.removeAllPendingNotificationRequests()
        guard enabled else { return }
        
        for entry in schedule.activeEntries {
            var title = entry.period.notificationTitle
            title.locale = locale
            var body = entry.period.notificationBody
            body.locale = locale
            
            let content = UNMutableNotificationContent()
            content.title = String(localized: title)
            content.body = String(localized: body)
            content.sound = .default
            
            let components = DateComponents(
                hour: entry.minutes / 60,
                minute: entry.minutes % 60
            )
            
            let trigger = UNCalendarNotificationTrigger(
                dateMatching: components,
                repeats: true
            )
            
            let request = UNNotificationRequest(
                identifier: "quote.\(entry.period.rawValue)",
                content: content,
                trigger: trigger
            )
            
            try? await center.add(request)
        }
    }
}
