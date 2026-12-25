//
//  QuoteCardView.swift
//  DailyQuotes
//
//  Created by Дмитрий Козлов on 13.09.26.
//

import SwiftUI

struct QuoteCardView: View {
    let quote: Quote
    var translation: TranslatedQuote? = nil
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(translation?.text ?? quote.text)
                .font(.system(.title2, design: .serif, weight: .medium))
                .fixedSize(horizontal: false, vertical: true)
                .contentTransition(.opacity)
            
            Text(translation?.author ?? quote.author)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .contentTransition(.opacity)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    QuoteCardView(quote: .sample)
}
