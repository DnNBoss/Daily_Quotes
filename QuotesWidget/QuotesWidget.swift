//
//  QuotesWidget.swift
//  QuotesWidgetExtension
//
//  Created by Dmitry Kozlov on 22.12.26.
//

import AppIntents
import SwiftUI
import WidgetKit

struct QuoteEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetQuoteSnapshot?
    let hasNewQuote: Bool
}

struct QuoteTimelineProvider: TimelineProvider {
    func placeholder(in context: Context) -> QuoteEntry {
        QuoteEntry(
            date: .now,
            snapshot: WidgetQuoteSnapshot(
                originalText: "What doesn't kill us makes us stronger",
                originalAuthor: "Friedrich Nietzsche",
                categories: [],
                displayedText: "What doesn't kill us makes us stronger",
                displayedAuthor: "Friedrich Nietzsche",
                badgeTime: .morning,
                nextQuoteAt: nil,
                isFavorite: true,
                languageRawValue: AppLanguage.system.rawValue
            ),
            hasNewQuote: false
        )
    }
    
    func getSnapshot(in context: Context, completion: @escaping (QuoteEntry) -> Void) {
        if context.isPreview {
            completion(placeholder(in: context))
            return
        }
        
        let snapshot = WidgetSnapshotStore.load()
        let hasNew = snapshot?.nextQuoteAt.map { $0 <= .now } ?? false
        completion(QuoteEntry(date: .now, snapshot: snapshot, hasNewQuote: hasNew))
    }
    
    func getTimeline(in context: Context, completion: @escaping (Timeline<QuoteEntry>) -> Void) {
        let now = Date.now
        guard let snapshot = WidgetSnapshotStore.load() else {
            let entry = QuoteEntry(date: now, snapshot: nil, hasNewQuote: false)
            completion(Timeline(entries: [entry], policy: .never))
            return
        }
        
        let alreadyDue = snapshot.nextQuoteAt.map { $0 <= now } ?? false
        var entries = [
            QuoteEntry(date: now, snapshot: snapshot, hasNewQuote: alreadyDue)
        ]
        
        if let nextDate = snapshot.nextQuoteAt, nextDate > now {
            entries.append(
                QuoteEntry(date: nextDate, snapshot: snapshot, hasNewQuote: true)
            )
        }
        
        completion(Timeline(entries: entries, policy: .never))
    }
}

struct QuotesWidgetView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.widgetRenderingMode) private var renderingMode
    
    let entry: QuoteEntry
    
    private var locale: Locale {
        guard let raw = entry.snapshot?.languageRawValue,
              let language = AppLanguage(rawValue: raw)
        else { return .current }
        return language.locale
    }
    
    var body: some View {
        Group {
            if let snapshot = entry.snapshot {
                switch family {
                case .systemMedium:
                    mediumContent(snapshot)
                default:
                    smallContent(snapshot)
                }
            } else {
                emptyContent
            }
        }
        .environment(\.locale, locale)
        .containerBackground(for: .widget) {
            ZStack {
                Color(uiColor: .secondarySystemGroupedBackground)
                if renderingMode == .fullColor {
                    Color.indigo.opacity(0.12)
                }
            }
        }
    }
    
    private func smallContent(_ snapshot: WidgetQuoteSnapshot) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(snapshot.displayedText)
                .font(.system(.subheadline, design: .serif, weight: .medium))
                .lineLimit(5)
                .minimumScaleFactor(0.8)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            
            HStack(spacing: 6) {
                if entry.hasNewQuote {
                    newQuoteIndicator
                        .transition(.opacity)
                } else {
                    Text(snapshot.displayedAuthor)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                
                Spacer(minLength: 4)
                
                favoriteButton(isFavorite: snapshot.isFavorite)
            }
        }
    }
    
    private func mediumContent(_ snapshot: WidgetQuoteSnapshot) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .center) {
                if let badgeTime = snapshot.badgeTime {
                    QuoteBadgeView(timeOfDay: badgeTime)
                }
                
                Spacer(minLength: 8)
                
                favoriteButton(isFavorite: snapshot.isFavorite)
            }
            
            Text("«\(snapshot.displayedText)»")
                .font(.system(.callout, design: .serif, weight: .medium))
                .lineLimit(4)
                .minimumScaleFactor(0.8)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            
            HStack(spacing: 8) {
                Text("- \(snapshot.displayedAuthor)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                
                Spacer(minLength: 8)
                
                if entry.hasNewQuote {
                    newQuoteIndicator
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(.quinary, in: .capsule)
                        .transition(.opacity)
                }
            }
            .frame(minHeight: 22)
        }
    }
    
    private var newQuoteIndicator: some View {
        HStack(spacing: 4) {
            Circle()
                .fill(Color.accentColor)
                .frame(width: 6, height: 6)
                .accessibilityHidden(true)
            
            Text("New quote")
                .font(.caption2.weight(.medium))
                .foregroundStyle(.primary)
                .lineLimit(1)
        }
    }
    
    private func favoriteButton(isFavorite: Bool) -> some View {
        Button(intent: ToggleFavoriteIntent()) {
            Image(systemName: isFavorite ? "heart.fill" : "heart")
                .font(family == .systemMedium ? .subheadline : .caption)
                .foregroundStyle(isFavorite ? .pink : .secondary)
                .contentTransition(.symbolEffect(.replace))
        }
        .buttonStyle(.plain)
        .invalidatableContent()
        .accessibilityLabel(isFavorite ? "Remove from favorites" : "Add to favorites")
    }
    
    private var emptyContent: some View {
        VStack(spacing: 8) {
            Image(systemName: "quote.opening")
                .font(.title2)
                .foregroundStyle(.secondary)
            
            Text("Open app to load a quote")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
    }
}

struct QuotesWidget: Widget {
    let kind = "QuotesWidget"
    
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: QuoteTimelineProvider()) { entry in
            QuotesWidgetView(entry: entry)
        }
        .configurationDisplayName("Quote of the day")
        .description("Shows your current quote and notifies when a new one is ready.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

#Preview("Small", as: .systemSmall) {
    QuotesWidget()
} timeline: {
    QuoteEntry(
        date: .now,
        snapshot: WidgetQuoteSnapshot(
            originalText: "What doesn't kill us makes us stronger",
            originalAuthor: "Friedrich Nietzsche",
            categories: [],
            displayedText: "Что нас не убивает, делает нас сильнее",
            displayedAuthor: "Фридрих Ницше",
            badgeTime: nil,
            nextQuoteAt: nil,
            isFavorite: true,
            languageRawValue: AppLanguage.ru.rawValue
        ),
        hasNewQuote: false
    )
    
    QuoteEntry(
        date: .now,
        snapshot: WidgetQuoteSnapshot(
            originalText: "What doesn't kill us makes us stronger",
            originalAuthor: "Friedrich Nietzsche",
            categories: [],
            displayedText: "Что нас не убивает, делает нас сильнее",
            displayedAuthor: "Фридрих Ницше",
            badgeTime: nil,
            nextQuoteAt: nil,
            isFavorite: false,
            languageRawValue: AppLanguage.ru.rawValue
        ),
        hasNewQuote: true
    )
}

#Preview("Medium", as: .systemMedium) {
    QuotesWidget()
} timeline: {
    QuoteEntry(
        date: .now,
        snapshot: WidgetQuoteSnapshot(
            originalText: "What doesn't kill us makes us stronger",
            originalAuthor: "Friedrich Nietzsche",
            categories: [],
            displayedText: "Что нас не убивает, делает нас сильнее",
            displayedAuthor: "Фридрих Ницше",
            badgeTime: .morning,
            nextQuoteAt: nil,
            isFavorite: true,
            languageRawValue: AppLanguage.ru.rawValue
        ),
        hasNewQuote: false
    )
    
    QuoteEntry(
        date: .now,
        snapshot: WidgetQuoteSnapshot(
            originalText: "What doesn't kill us makes us stronger",
            originalAuthor: "Friedrich Nietzsche",
            categories: [],
            displayedText: "Что нас не убивает, делает нас сильнее",
            displayedAuthor: "Фридрих Ницше",
            badgeTime: .morning,
            nextQuoteAt: nil,
            isFavorite: true,
            languageRawValue: AppLanguage.ru.rawValue
        ),
        hasNewQuote: true
    )
}
