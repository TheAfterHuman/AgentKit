//
//  AgentError.swift
//  AgentKit
//
//  Created by Ajay S on 19/11/26.
//

import Foundation

public enum AgentError: Error, Sendable {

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
}
