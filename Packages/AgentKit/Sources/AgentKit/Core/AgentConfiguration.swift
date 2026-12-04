//
//  AgentConfiguration.swift
//  AgentKit
//
//  Created by Ajay S on 19/11/26.
//

import Foundation

public struct AgentConfiguration: Sendable {

    /// Maximum number of reasoning and execution iterations.
    public let maxIterations: Int

    /// Maximum duration allowed for an individual provider request.
    public let requestTimeout: Duration

    /// Optional system instructions for the agent.
    public let systemPrompt: String?

    /// Maximum number of tools that can execute concurrently.
    public let maxConcurrentToolCalls: Int

    public init(
        maxIterations: Int = 10,
        requestTimeout: Duration = .seconds(30),
        systemPrompt: String? = nil,
        maxConcurrentToolCalls: Int = 3
    ) throws {
        guard maxIterations > 0 else {
            throw AgentError.invalidConfiguration(
                "maxIterations must be greater than zero."
            )
        }

        guard requestTimeout > .zero else {
            throw AgentError.invalidConfiguration(
                "requestTimeout must be greater than zero."
            )
        }

        guard maxConcurrentToolCalls > 0 else {
            throw AgentError.invalidConfiguration(
                "maxConcurrentToolCalls must be greater than zero."
            )
        }

        self.maxIterations = maxIterations
        self.requestTimeout = requestTimeout
        self.systemPrompt = systemPrompt
        self.maxConcurrentToolCalls = maxConcurrentToolCalls
    }
}
