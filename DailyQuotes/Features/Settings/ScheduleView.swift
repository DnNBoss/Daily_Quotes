//
//  ScheduleView.swift
//  DailyQuotes
//
//  Created by Dmitry Kozlov on 2.12.26.
//

import SwiftUI

struct ScheduleView: View {
    @Environment(AppSettings.self) private var settings
    
    private var isDefaultSchedule: Bool {
        settings.schedule == QuoteSchedule()
    }
    
    var body: some View {
        @Bindable var settings = settings
        
        Form {
            Section {
                row(for: .morning, entry: $settings.schedule.morning)
                row(for: .afternoon, entry: $settings.schedule.afternoon)
                row(for: .evening, entry: $settings.schedule.evening)
            } footer: {
                Text("Choose one, two, or three quotes a day and when each arrives.")
            }
            
            Section {
                Button("Reset to default") {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    settings.schedule = QuoteSchedule()
                }
                .disabled(isDefaultSchedule)
            }
        }
        .animation(.default, value: settings.schedule)
        .navigationTitle("Daily quotes")
        .navigationBarTitleDisplayMode(.inline)
    }
    
    private func row(for period: TimeOfDay, entry: Binding<QuoteSchedule.Entry>) -> some View {
        let isEnabled = entry.wrappedValue.isEnabled
        let isLocked = isEnabled && settings.schedule.enabledCount == 1
        
        return HStack(spacing: 12) {
            Label {
                Text(period.title)
            } icon: {
                Image(systemName: period.symbol)
            }
            .foregroundStyle(isEnabled ? .primary : .secondary)
            
            Spacer()
            
            if isEnabled {
                DatePicker(
                    selection: timeBinding(for: entry),
                    in: dateRange(for: period),
                    displayedComponents: .hourAndMinute
                ) {
                    Text(period.title)
                }
                .labelsHidden()
            }
            
            Toggle(isOn: entry.isEnabled) {
                Text(period.title)
            }
            .labelsHidden()
            .disabled(isLocked)
        }
    }
    
    private func timeBinding(for entry: Binding<QuoteSchedule.Entry>) -> Binding<Date> {
        Binding(
            get: { Calendar.current.date(atMinutes: entry.wrappedValue.minutes, on: .now) ?? .now },
            set: { entry.wrappedValue.minutes = Calendar.current.minutesSinceMidnight(of: $0) }
        )
    }
    
    private func dateRange(for period: TimeOfDay) -> ClosedRange<Date> {
        let range = period.minutesRange
        let start = Calendar.current.date(atMinutes: range.lowerBound, on: .now) ?? .now
        let end = Calendar.current.date(atMinutes: range.upperBound, on: .now) ?? start
        
        return start...end
    }
}

#Preview {
    NavigationStack {
        ScheduleView()
    }
    .environment(PreviewData.settings)
}
