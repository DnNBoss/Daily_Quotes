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
    
    var message: LocalizedStringResource {
        switch self {
        case .invalidURL:
            "Failed to form the URL"
        case .unauthorized:
            "Invalid API key"
        case .rateLimitExceeded:
            "Rate limit exceeded. Please try again later"
        case .server(status: let status):
            "The server returned an error: \(status)"
        case .emptyResponse:
            "Empty response from the server"
        case .decoding(let error):
            "Failed to decode the response: \(error.localizedDescription)"
        case .network(let error):
            "The internet connection appears to be offline. Please check your connection and try again later. Network error: \(error.localizedDescription)."
        }
    }
    
    var errorDescription: String? {
        String(localized: message)
    }
}
