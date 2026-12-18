//
//  ScheduleSectionView.swift
//  DailyQuotes
//
//  Created by Dmitry Kozlov on 3.12.26.
//

import SwiftUI

struct ScheduleSectionView: View {
    @Environment(AppSettings.self) private var settings
    
    var body: some View {
        Section("Quotes schedule") {
            NavigationLink {
                ScheduleView()
            } label: {
                LabeledContent("Schedule") {
                    Text("\(settings.schedule.enabledCount) / day")
                }
            }
        }
    }
}

#Preview {
    ScheduleSectionView()
        .environment(PreviewData.settings)
}
