//
//  AgentRunTime.swift
//  AgentKit
//
//  Created by Ajay S on 04/12/26.
//

import Foundation

actor AgentRuntime {
    private let provider: any LLMProvider
    private let model: String
    private let tools: ToolRegistry?
    private let configuration: AgentConfiguration

    init(
        provider: any LLMProvider,
        model: String,
        tools: ToolRegistry?,
        configuration: AgentConfiguration
    ) {
        self.provider = provider
        self.model = model
        self.tools = tools
        self.configuration = configuration
    }

    func run(_ prompt: String) async throws -> AgentResponse {
        var messages: [ProviderMessage] = []
        var actions: [ActionResult] = []
        var lastText = ""
        var iterations = 0

        if let systemPrompt = configuration.systemPrompt {
            messages.append(
                ProviderMessage(role: .system, content: systemPrompt)
            )
        }

        messages.append(
            ProviderMessage(role: .user, content: prompt)
        )

        for iteration in 1...configuration.maxIterations {
            try Task.checkCancellation()
            iterations = iteration

            let definitions = try await toolDefinitions()

            let request = ProviderRequest(
                model: model,
                messages: messages,
                tools: definitions
            )

            let response = try await provider.generate(request: request)
            try Task.checkCancellation()

            lastText = response.text ?? ""

            // No tool calls: the model has returned its response.
            guard !response.toolCalls.isEmpty else {
                return AgentResponse(
                    text: lastText,
                    isCompleted: response.finishReason == .stop,
                    iterations: iterations,
                    actions: actions
                )
            }

            // Preserve the assistant's tool-call message in history.
            messages.append(
                ProviderMessage(
                    role: .assistant,
                    content: lastText,
                    toolCalls: response.toolCalls
                )
            )

            let outcomes = try await executeToolCalls(response.toolCalls)

            // Append results in the original tool-call order.
            for outcome in outcomes {
                actions.append(outcome.actionResult)

                messages.append(
                    ProviderMessage(
                        role: .tool,
                        content: outcome.content,
                        toolCallID: outcome.toolCallID,
                        toolName: outcome.toolName
                    )
                )
            }
        }

        // The iteration limit was reached.
        return AgentResponse(
            text: lastText,
            isCompleted: false,
            iterations: iterations,
            actions: actions
        )
    }

    private func toolDefinitions() async throws
        -> [ProviderToolDefinition] {

        guard let tools else {
            return []
        }

        let registeredTools = await tools.allTools()

        return try registeredTools.map { tool in
            guard case .object(let parameters) = tool.parameters else {
                throw AgentError.executionFailed(
                    "Tool '\(tool.name)' must have an object parameter schema."
                )
            }

            return ProviderToolDefinition(
                name: tool.name,
                description: tool.description,
                parameters: parameters
            )
        }
    }

    private func executeToolCalls(
        _ calls: [ProviderToolCall]
    ) async throws -> [ToolExecutionOutcome] {

        let limit = configuration.maxConcurrentToolCalls
        var outcomes: [ToolExecutionOutcome] = []

        for start in stride(from: 0, to: calls.count, by: limit) {
            let end = min(start + limit, calls.count)
            let batch = Array(calls[start..<end])

            let batchOutcomes = try await withThrowingTaskGroup(
                of: ToolExecutionOutcome.self
            ) { group in

                for (offset, call) in batch.enumerated() {
                    let index = start + offset

                    group.addTask {
                        try await Self.execute(
                            call,
                            index: index,
                            registry: self.tools
                        )
                    }
                }

                var results: [ToolExecutionOutcome] = []

                for try await result in group {
                    results.append(result)
                }

                return results.sorted { $0.index < $1.index }
            }

            outcomes.append(contentsOf: batchOutcomes)
        }

        return outcomes
    }

    private nonisolated static func execute(
        _ call: ProviderToolCall,
        index: Int,
        registry: ToolRegistry?
    ) async throws -> ToolExecutionOutcome {

        do {
            guard let registry else {
                throw ToolError.unknownTool(call.name)
            }

            let arguments = try JSONDecoder().decode(
                AgentTool.Arguments.self,
                from: Data(call.arguments.utf8)
            )

            let result = try await registry.execute(
                name: call.name,
                arguments: arguments
            )

            let data = try JSONEncoder().encode(result)
            let content = String(decoding: data, as: UTF8.self)

            return ToolExecutionOutcome(
                index: index,
                toolCallID: call.id,
                toolName: call.name,
                content: content,
                actionResult: ActionResult(
                    actionName: call.name,
                    executionSource: .developerTool,
                    status: .success
                )
            )

        } catch is CancellationError {
            throw CancellationError()

        } catch {
            let message = String(describing: error)

            let errorData = try? JSONEncoder().encode(
                JSONValue.object([
                    "error": .string(message)
                ])
            )

            return ToolExecutionOutcome(
                index: index,
                toolCallID: call.id,
                toolName: call.name,
                content: errorData.map {
                    String(decoding: $0, as: UTF8.self)
                } ?? message,
                actionResult: ActionResult(
                    actionName: call.name,
                    executionSource: .developerTool,
                    status: .failure,
                    errorMessage: message
                )
            )
        }
    }
}

private struct ToolExecutionOutcome: Sendable {
    let index: Int
    let toolCallID: String
    let toolName: String
    let content: String
    let actionResult: ActionResult
}
