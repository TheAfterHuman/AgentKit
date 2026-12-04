//
//  AgentResponse.swift
//  AgentKit
//
//  Created by Ajay S on 19/11/26.
//

import Foundation

public struct AgentResponse: Sendable, Equatable {

    /// The agent's natural-language response.
    public let text: String

    /// Whether the requested task was completed successfully.
    public let isCompleted: Bool

    /// Number of LLM reasoning iterations.
    public let iterations: Int

    /// Record of action execution attempts.
    public let actions: [ActionResult]

    public init(
        text: String,
        isCompleted: Bool,
        iterations: Int,
        actions: [ActionResult]
    ) {
        self.text = text
        self.isCompleted = isCompleted
        self.iterations = iterations
        self.actions = actions
    }
}
