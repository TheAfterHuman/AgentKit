//
//  ToolRegistry.swift
//  AgentKit
//
//  Created by Ajay S on 30/11/26.
//

import Foundation

/// Stores and manages tools available to an agent.
public actor ToolRegistry {
    private var tools: [String: AgentTool] = [:]

    public init() {}

    /// Registers a tool.
    public func register(_ tool: AgentTool) throws {
        guard !tools.keys.contains(tool.name) else {
            throw ToolError.duplicateTool(tool.name)
        }

        tools[tool.name] = tool
    }

    /// Returns a registered tool by name.
    public func tool(named name: String) throws -> AgentTool {
        guard let tool = tools[name] else {
            throw ToolError.unknownTool(name)
        }

        return tool
    }

    /// Returns definitions for all registered tools.
    public func allTools() -> [AgentTool] {
        Array(tools.values)
    }

    /// Executes a registered tool.
    public func execute(
        name: String,
        arguments: AgentTool.Arguments
    ) async throws -> JSONValue {
        let tool = try tool(named: name)

        do {
            return try await tool.execute(arguments: arguments)
        } catch is CancellationError {
            throw CancellationError()
        } catch let error as ToolError {
            throw error
        } catch {
            throw ToolError.executionFailed(
                "Tool '\(name)' failed: \(error.localizedDescription)"
            )
        }
    }
}

