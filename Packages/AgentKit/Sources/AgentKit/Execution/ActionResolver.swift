//
//  ActionResolver.swift
//  AgentKit
//
//  Created by Ajay S on 21/12/26.
//

import Foundation

struct ActionResolver: Sendable {
    private let tools: ToolRegistry?

    private let capabilities: [String: any AgentAction] = [:]

    init(tools: ToolRegistry? = nil) {
        self.tools = tools
    }

    func resolve(named name: String) async throws -> ResolvedAction {

        // Developer tools take precedence.
        if let tools {
            do {
                let tool = try await tools.tool(named: name)

                return ResolvedAction(
                    action: tool,
                    executionSource: .developerTool
                ) { arguments in
                    try await tools.execute(
                        name: tool.name,
                        arguments: arguments
                    )
                }

            } catch ToolError.unknownTool(_) {
                // Continue searching AgentKit capabilities.
            }
        }

        guard let capability = capabilities[name] else {
            throw ToolError.unknownTool(name)
        }

        return ResolvedAction(
            action: capability,
            executionSource: .agentKitCapability
        ) { arguments in
            try await capability.execute(arguments: arguments)
        }
    }

    func allActions() async -> [ResolvedAction] {
        let developerTools = await tools?.allTools() ?? []
        let developerToolNames = Set(developerTools.map(\.name))

        let developerActions = developerTools.map { tool in
            ResolvedAction(
                action: tool,
                executionSource: .developerTool
            ) { arguments in
                try await self.tools!.execute(
                    name: tool.name,
                    arguments: arguments
                )
            }
        }

        let agentKitActions = capabilities.values
            .filter { !developerToolNames.contains($0.name) }
            .map { capability in
                ResolvedAction(
                    action: capability,
                    executionSource: .agentKitCapability
                ) { arguments in
                    try await capability.execute(arguments: arguments)
                }
            }

        return developerActions + agentKitActions
    }
}
