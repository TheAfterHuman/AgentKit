//
//  AgentAction.swift
//  AgentKit
//
//  Created by Ajay S on 21/12/26.
//

import Foundation

protocol AgentAction: Sendable {
    var name: String { get }
    var description: String { get }
    var parameters: JSONValue { get }

    func execute(
        arguments: [String: JSONValue]
    ) async throws -> JSONValue
}
