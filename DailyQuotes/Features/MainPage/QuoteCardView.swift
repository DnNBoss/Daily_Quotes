//
//  QuoteCardView.swift
//  DailyQuotes
//
//  Created by Дмитрий Козлов on 13.09.26.
//

import SwiftUI

struct QuoteCardView: View {
    @State private var showingOriginal = false
    
    let quote: Quote
    var translatedText: String? = nil
    
    private var displayedText: String {
        if let translatedText, !showingOriginal {
            translatedText
        } else {
            quote.text
        }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(displayedText)
                .font(.system(.title2, design: .serif, weight: .medium))
                .fixedSize(horizontal: false, vertical: true)
            
            Text(quote.author)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            
            if translatedText != nil {
                Button {
                    showingOriginal.toggle()
                } label: {
                    Text(showingOriginal ? "Show translation" : "Show original")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .onChange(of: translatedText) {
            showingOriginal = false
        }
    }
}

#Preview {
    QuoteCardView(quote: .sample)
}
