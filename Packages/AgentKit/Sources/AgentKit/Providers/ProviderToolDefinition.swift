//
//  ProviderToolDefinition.swift
//  AgentKit
//
//  Created by Ajay S on 19/11/26.
//

import Foundation

/// Describes a tool that an LLM provider can make available to a model.
public struct ProviderToolDefinition: Sendable, Equatable {
    public let name: String
    public let description: String
    public let parameters: [String: JSONValue]

    public init(
        name: String,
        description: String,
        parameters: [String: JSONValue]
    ) {
        self.name = name
        self.description = description
        self.parameters = parameters
    }
}

