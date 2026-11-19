//
//  ProviderToolDefinition.swift
//  AgentKit
//
//  Created by Ajay S on 19/11/26.
//

import Foundation

/// Describes a tool that an LLM provider can make available to a model.
public struct ProviderToolDefinition: Sendable, Equatable {

    /// Unique name of the tool.
    public let name: String

    /// Explains what the tool does.
    public let description: String

    /// JSON Schema describing the tool's input arguments.
    public let parameters: String

    public init(
        name: String,
        description: String,
        parameters: String
    ) {
        self.name = name
        self.description = description
        self.parameters = parameters
    }
}

