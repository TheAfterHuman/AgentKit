//
//  Agent.swift
//  AgentKit
//
//  Created by Ajay S on 04/12/26.
//

import Foundation

/// The public entry point for interacting with an AgentKit agent.
public struct Agent: Sendable {
    private let runtime: AgentRuntime

    /// Creates an agent with an LLM provider and optional developer tools.
    ///
    /// - Parameters:
    ///   - provider: The model-agnostic LLM provider.
    ///   - model: The model identifier understood by the provider.
    ///   - tools: Optional registry of developer-provided tools.
    ///   - configuration: Optional agent configuration. Defaults are used when nil.
    public init(provider: any LLMProvider, model: String, tools: ToolRegistry? = nil, configuration: AgentConfiguration? = nil) throws {
        let resolvedConfiguration = try configuration ?? AgentConfiguration()

        self.runtime = AgentRuntime(
            provider: provider,
            model: model,
            tools: tools,
            configuration: resolvedConfiguration
        )
    }

    /// Runs the agent for the supplied prompt.
    ///
    /// - Parameter prompt: The task or instruction for the agent.
    /// - Returns: The agent's response and execution details.
    public func run(_ prompt: String) async throws -> AgentResponse {
        try await runtime.run(prompt)
    }
}
