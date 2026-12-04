//
//  ProviderError.swift
//  AgentKit
//
//  Created by Ajay S on 19/11/26.
//

import Foundation

public enum ProviderError: Error, Sendable, Equatable, LocalizedError {
    case invalidRequest(String)
    case authenticationFailed
    case rateLimitExceeded
    case timeout
    case invalidResponse(String)
    case providerFailure(String)

    case apiError(
        statusCode: Int,
        message: String,
        type: String?,
        code: String?
    )
    
    public var errorDescription: String? {
        switch self {
        case .invalidRequest(let message):
            return "Invalid provider request: \(message)"

        case .authenticationFailed:
            return "Provider authentication failed. Check your API key."

        case .rateLimitExceeded:
            return "Provider rate limit exceeded. Try again later."

        case .timeout:
            return "Provider request timed out."

        case .invalidResponse(let message):
            return "Invalid response from provider: \(message)"

        case .providerFailure(let message):
            return "Provider request failed: \(message)"

        case .apiError(let statusCode, let message, let type, let code):
            var description = "Provider API error (HTTP \(statusCode)): \(message)"

            if let type {
                description += " [\(type)]"
            }

            if let code {
                description += " [\(code)]"
            }

            return description
        }
    }
}

