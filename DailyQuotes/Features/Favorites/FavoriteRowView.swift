//
//  FavoriteRowView.swift
//  DailyQuotes
//
//  Created by Дмитрий Козлов on 14.10.26.
//

import SwiftUI

struct FavoriteRowView: View {
    let quote: Quote
    var translation: TranslatedQuote? = nil
    
    private var displayedCategories: [String] {
        translation?.categories ?? quote.categories
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("«\(translation?.text ?? quote.text)»")
                .font(.system(.body, design: .serif, weight: .medium))
            
            Text("- \(translation?.author ?? quote.author)")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            
            if !displayedCategories.isEmpty {
                HStack {
                    ForEach(displayedCategories.prefix(4), id: \.self) { category in
                        Text(category.capitalized)
                            .lineLimit(1)
                            .font(.caption)
                            .padding(8)
                            .background(.quinary, in: .capsule)
                    }
                }
            }
        }
    }
}

#Preview {
    FavoriteRowView(quote: .sample)
}
