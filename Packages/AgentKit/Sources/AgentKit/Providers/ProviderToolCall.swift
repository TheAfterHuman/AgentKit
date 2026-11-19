//
//  ProviderToolCall.swift
//  AgentKit
//
//  Created by Ajay S on 19/11/26.
//

import Foundation

/// Represents a tool invocation requested by an LLM.
public struct ProviderToolCall: Sendable, Equatable {

    /// Unique identifier assigned to this tool invocation.
    public let id: String

    /// Name of the requested tool.
    public let name: String

    /// JSON-encoded arguments for the tool.
    public let arguments: String

    public init(
        id: String,
        name: String,
        arguments: String
    ) {
        self.id = id
        self.name = name
        self.arguments = arguments
    }
}

