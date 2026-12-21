//
//  ResolvedAction.swift
//  AgentKit
//
//  Created by Ajay S on 21/12/26.
//

import Foundation

struct ResolvedAction: Sendable {
    let name: String
    let description: String
    let parameters: JSONValue
    let executionSource: ActionResult.ExecutionSource

    private let executor: @Sendable (
        [String: JSONValue]
    ) async throws -> JSONValue

    init(
        action: any AgentAction,
        executionSource: ActionResult.ExecutionSource,
        executor: @escaping @Sendable (
            [String: JSONValue]
        ) async throws -> JSONValue
    ) {
        self.name = action.name
        self.description = action.description
        self.parameters = action.parameters
        self.executionSource = executionSource
        self.executor = executor
    }

    func execute(
        arguments: [String: JSONValue]
    ) async throws -> JSONValue {
        try await executor(arguments)
    }
}
