//
//  ActionsView.swift
//  DailyQuotes
//
//  Created by Дмитрий Козлов on 13.09.26.
//

import SwiftUI

struct ActionsView: View {
    let shareText: String?
    let isFavorite: Bool
    let onToggleFavorite: () -> Void
    let onTranslate: () -> Void
    
    var body: some View {
        HStack(spacing: 0) {
            Button(action: onToggleFavorite) {
                label(
                    "Favorite",
                    systemImage: isFavorite ? "heart.fill" : "heart",
                    tint: isFavorite ? .pink : .primary
                )
            }
            .symbolEffect(.bounce, value: isFavorite)
            .animation(.easeInOut(duration: 0.2), value: isFavorite)
            .accessibilityLabel(isFavorite ? "Remove from favorites" : "Add to favorites")
            
            Spacer()
            
            Button {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                onTranslate()
            } label: {
                    label("Translate", systemImage: "translate")
            }
            
            Spacer()
            
            ShareLink(
                item: shareText ?? "",
                preview: SharePreview("Quote of the day", image: Image("ShareIcon"))
            ) {
                label(
                    "Share",
                    systemImage: "square.and.arrow.up"
                )
            }
            .simultaneousGesture(TapGesture().onEnded {
                guard shareText != nil else { return }
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
            })
        }
        .buttonStyle(.plain)
        .disabled(shareText == nil)
        .padding(.horizontal, 48)
        .frame(maxWidth: .infinity)
    }
    
    private func label(
        _ title: LocalizedStringKey,
        systemImage: String,
        tint: Color = .primary
    ) -> some View {
        VStack(spacing: 6) {
            Image(systemName: systemImage)
                .font(.title2)
            
            Text(title)
                .font(.caption)
        }
        .foregroundStyle(tint)
    }
}

#Preview {
    ActionsView(
        shareText: Quote.sample.shareText,
        isFavorite: false,
        onToggleFavorite: { },
        onTranslate: { }
    )
}
