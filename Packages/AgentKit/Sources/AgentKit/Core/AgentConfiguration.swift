//
//  AgentConfiguration.swift
//  AgentKit
//
//  Created by Ajay S on 19/11/26.
//

import Foundation

public struct AgentConfiguration: Sendable {
    public let maxIterations: Int
    public let systemPrompt: String?
    public let maxConcurrentToolCalls: Int

    public init(
        maxIterations: Int = 10,
        systemPrompt: String? = nil,
        maxConcurrentToolCalls: Int = 3
    ) throws {
        guard maxIterations > 0 else {
            throw AgentError.invalidConfiguration(
                "maxIterations must be greater than zero."
            )
        }

        guard maxConcurrentToolCalls > 0 else {
            throw AgentError.invalidConfiguration(
                "maxConcurrentToolCalls must be greater than zero."
            )
        }

        self.maxIterations = maxIterations
        self.systemPrompt = systemPrompt
        self.maxConcurrentToolCalls = maxConcurrentToolCalls
    }
}
