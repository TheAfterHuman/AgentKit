//
//  DeveloperTool.swift
//  AgentKit
//
//  Created by Ajay S on 30/11/26.
//

import Foundation

/// Represents an executable tool that an agent can invoke.
public struct DeveloperTool: AgentAction {
    public typealias Arguments = [String: JSONValue]
    public typealias Handler = @Sendable (Arguments) async throws -> JSONValue

    public let name: String
    public let description: String
    public let parameters: JSONValue
    public let handler: Handler

    public init(
        name: String,
        description: String,
        parameters: JSONValue,
        handler: @escaping Handler
    ) throws {
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw ToolError.invalidDefinition("Tool name cannot be empty.")
        }

        guard !description.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw ToolError.invalidDefinition("Tool description cannot be empty.")
        }

        guard case .object = parameters else {
            throw ToolError.invalidDefinition(
                "Tool parameters must be a JSON object."
            )
        }

        self.name = name
        self.description = description
        self.parameters = parameters
        self.handler = handler
    }

    public func execute(
        arguments: Arguments
    ) async throws -> JSONValue {
        try await handler(arguments)
    }
}


