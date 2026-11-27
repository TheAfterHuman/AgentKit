//
//  ProviderError.swift
//  AgentKit
//
//  Created by Ajay S on 19/11/26.
//

import Foundation

public enum ProviderError: Error, Sendable, Equatable {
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
}

