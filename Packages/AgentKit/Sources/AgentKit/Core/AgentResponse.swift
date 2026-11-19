//
//  AgentResponse.swift
//  AgentKit
//
//  Created by Ajay S on 19/11/26.
//

import Foundation

public struct AgentResponse: Sendable {

    /// The agent's natural-language response.
    public let text: String

    /// Whether the requested task was completed successfully.
    public let isCompleted: Bool

    public init(text: String, isCompleted: Bool) {
        self.text = text
        self.isCompleted = isCompleted
    }
}
