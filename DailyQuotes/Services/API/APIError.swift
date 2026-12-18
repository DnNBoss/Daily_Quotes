//
//  APIError.swift
//  DailyQuotes
//
//  Created by Дмитрий Козлов on 22.09.26.
//

import Foundation

enum APIError: LocalizedError {
    case invalidURL
    case unauthorized
    case rateLimitExceeded
    case server(status: Int)
    case emptyResponse
    case decoding(Error)
    case network(Error)
    
    var errorDescription: String? {
        switch self {
        case .invalidURL:
            String(localized: "Failed to form the URL")
        case .unauthorized:
            String(localized: "Invalid API key")
        case .rateLimitExceeded:
            String(localized: "Rate limit exceeded. Please try again later")
        case .server(status: let status):
            String(localized: "The server returned an error: \(status)")
        case .emptyResponse:
            String(localized: "Empty response from the server")
        case .decoding(let error):
            String(localized: "Failed to decode the response: \(error.localizedDescription)")
        case .network(let error):
            String(localized: "The internet connection appears to be offline. Please check your connection and try again later. Network error: \(error.localizedDescription).")
        }
    }
}
