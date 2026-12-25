//
//  AppearanceSectionView.swift
//  DailyQuotes
//
//  Created by Dmitry Kozlov on 18.11.26.
//

import SwiftUI

struct AppearanceSectionView: View {
    @Environment(AppSettings.self) private var settings
    
    var body: some View {
        @Bindable var settings = settings
        
        Section("Appearance") {
            Picker("Theme", selection: $settings.theme) {
                ForEach(AppTheme.allCases) { theme in
                    Text(theme.title).tag(theme)
                }
            }
            .pickerStyle(.segmented)
            .sensoryFeedback(.selection, trigger: settings.theme)
            
            Picker("Language", selection: $settings.language) {
                ForEach(AppLanguage.allCases) { language in
                    if let nativeName = language.nativeName {
                        Text(verbatim: nativeName).tag(language)
                    } else {
                        Text("System").tag(language)
                    }
                }
            }
            .pickerStyle(.menu)
        }
    }
}

#Preview {
    Form {
        AppearanceSectionView()
            .environment(PreviewData.settings)
    }
}
