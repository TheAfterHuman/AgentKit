//
//  ProviderError.swift
//  AgentKit
//
//  Created by Ajay S on 19/11/26.
//

import Foundation

/// Represents errors originating from an LLM provider.
public enum ProviderError: Error, Sendable, Equatable {

    /// The provider rejected the request.
    case invalidRequest(String)

    /// Authentication failed.
    case authenticationFailed

    /// The provider's rate limit was exceeded.
    case rateLimitExceeded

    /// The provider request timed out.
    case timeout

    /// The provider returned an unexpected response.
    case invalidResponse(String)

    /// The provider encountered an internal error.
    case providerFailure(String)
}

