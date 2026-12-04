//
//  AgentError.swift
//  AgentKit
//
//  Created by Ajay S on 19/11/26.
//

import Foundation

public enum AgentError: Error, Sendable, LocalizedError {

    /// The agent configuration is invalid.
    case invalidConfiguration(String)

    /// No LLM provider has been configured.
    case providerNotConfigured

    /// The LLM provider returned an error.
    case providerError(String)

    /// The agent exceeded its maximum execution iterations.
    case maxIterationsExceeded

    /// The requested tool does not exist.
    case toolNotFound(String)

    /// The requested action requires user approval.
    case approvalRequired(String)

    /// An action failed during execution.
    case executionFailed(String)

    /// The operation was cancelled.
    case cancelled
    
    public var errorDescription: String? {
        switch self {
        case .invalidConfiguration(let message):
            return "Invalid AgentKit configuration: \(message)"

        case .providerNotConfigured:
            return "No LLM provider has been configured."

        case .providerError(let message):
            return "AgentKit provider error: \(message)"

        case .maxIterationsExceeded:
            return "Agent reached its maximum reasoning iterations."

        case .toolNotFound(let name):
            return "Tool '\(name)' was not found in the registry."

        case .approvalRequired(let message):
            return "Action requires approval: \(message)"

        case .executionFailed(let message):
            return "Action execution failed: \(message)"

        case .cancelled:
            return "Agent execution was cancelled."
        }
    }
}
