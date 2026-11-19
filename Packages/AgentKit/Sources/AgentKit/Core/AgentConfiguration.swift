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

    public init(
        maxIterations: Int = 10,
        requestTimeout: Duration = .seconds(30),
        systemPrompt: String? = nil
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

        self.maxIterations = maxIterations
        self.requestTimeout = requestTimeout
        self.systemPrompt = systemPrompt
    }
}
