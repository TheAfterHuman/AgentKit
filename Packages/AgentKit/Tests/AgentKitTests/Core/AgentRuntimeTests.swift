//
//  AgentRuntimeTests.swift
//  AgentKit
//
//  Created by Ajay S on 04/12/26.
//

import XCTest
@testable import AgentKit

final class AgentRuntimeTests: XCTestCase {

    func testRunReturnsTextWhenNoToolCalls() async throws {
        let provider = MockLLMProvider(
            responses: [
                ProviderResponse(
                    text: "Hello!",
                    finishReason: .stop
                )
            ]
        )

        let configuration = try AgentConfiguration()
        let runtime = AgentRuntime(
            provider: provider,
            model: "test-model",
            tools: nil,
            configuration: configuration
        )

        let response = try await runtime.run("Say hello")

        XCTAssertEqual(response.text, "Hello!")
        XCTAssertTrue(response.isCompleted)
        XCTAssertEqual(response.iterations, 1)
        XCTAssertTrue(response.actions.isEmpty)
    }

    func testRunReturnsIncompleteWhenMaxIterationsReached() async throws {
        let provider = MockLLMProvider(
            responses: [
                ProviderResponse(
                    text: "Working...",
                    toolCalls: [
                        ProviderToolCall(
                            id: "call-1",
                            name: "unknown_tool",
                            arguments: "{}"
                        )
                    ],
                    finishReason: .toolCalls
                ),
                ProviderResponse(
                    text: "Still working...",
                    toolCalls: [
                        ProviderToolCall(
                            id: "call-2",
                            name: "unknown_tool",
                            arguments: "{}"
                        )
                    ],
                    finishReason: .toolCalls
                )
            ]
        )

        let configuration = try AgentConfiguration(maxIterations: 2)

        let runtime = AgentRuntime(
            provider: provider,
            model: "test-model",
            tools: nil,
            configuration: configuration
        )

        let response = try await runtime.run("Do something")

        XCTAssertFalse(response.isCompleted)
        XCTAssertEqual(response.iterations, 2)
        XCTAssertEqual(response.actions.count, 2)
    }

    func testRunRecordsSuccessfulToolExecution() async throws {
        let tool = try AgentTool(
            name: "get_balance",
            description: "Gets account balance",
            parameters: .object([:])
        ) { _ in
            .number(1500)
        }

        let registry = ToolRegistry()
        try await registry.register(tool)

        let provider = MockLLMProvider(
            responses: [
                ProviderResponse(
                    text: nil,
                    toolCalls: [
                        ProviderToolCall(
                            id: "call-1",
                            name: "get_balance",
                            arguments: "{}"
                        )
                    ],
                    finishReason: .toolCalls
                ),
                ProviderResponse(
                    text: "Your balance is 1500.",
                    finishReason: .stop
                )
            ]
        )

        let runtime = AgentRuntime(
            provider: provider,
            model: "test-model",
            tools: registry,
            configuration: try AgentConfiguration()
        )

        let response = try await runtime.run("What's my balance?")

        XCTAssertTrue(response.isCompleted)
        XCTAssertEqual(response.text, "Your balance is 1500.")
        XCTAssertEqual(response.iterations, 2)
        XCTAssertEqual(response.actions.count, 1)
        XCTAssertEqual(response.actions.first?.status, .success)

        let requests = provider.requests()
        XCTAssertEqual(requests.count, 2)

        let toolMessages = requests[1].messages.filter {
            $0.role == .tool
        }

        XCTAssertEqual(toolMessages.count, 1)
        XCTAssertEqual(toolMessages.first?.toolCallID, "call-1")
        XCTAssertEqual(toolMessages.first?.content, "1500")
    }

    func testRunRecordsFailedToolExecution() async throws {
        let provider = MockLLMProvider(
            responses: [
                ProviderResponse(
                    text: nil,
                    toolCalls: [
                        ProviderToolCall(
                            id: "call-1",
                            name: "missing_tool",
                            arguments: "{}"
                        )
                    ],
                    finishReason: .toolCalls
                ),
                ProviderResponse(
                    text: "I couldn't execute that action.",
                    finishReason: .stop
                )
            ]
        )

        let runtime = AgentRuntime(
            provider: provider,
            model: "test-model",
            tools: ToolRegistry(),
            configuration: try AgentConfiguration()
        )

        let response = try await runtime.run("Run the missing tool")

        XCTAssertTrue(response.isCompleted)
        XCTAssertEqual(response.actions.count, 1)
        XCTAssertEqual(response.actions.first?.status, .failure)
        XCTAssertEqual(
            response.actions.first?.executionSource,
            .developerTool
        )
    }
    
    func testRunRespectsMaxConcurrentToolCalls() async throws {
        let tracker = ConcurrencyTracker()

        let registry = ToolRegistry()

        for name in ["tool_a", "tool_b", "tool_c"] {
            try await registry.register(
                AgentTool(
                    name: name,
                    description: "Test tool",
                    parameters: .object([:])
                ) { _ in
                    await tracker.begin()
                    try await Task.sleep(for: .milliseconds(100))
                    await tracker.end()
                    return .string("success")
                }
            )
        }

        let provider = MockLLMProvider(
            responses: [
                ProviderResponse(
                    toolCalls: [
                        ProviderToolCall(id: "1", name: "tool_a", arguments: "{}"),
                        ProviderToolCall(id: "2", name: "tool_b", arguments: "{}"),
                        ProviderToolCall(id: "3", name: "tool_c", arguments: "{}")
                    ],
                    finishReason: .toolCalls
                ),
                ProviderResponse(text: "Completed", finishReason: .stop)
            ]
        )

        let runtime = AgentRuntime(
            provider: provider,
            model: "test-model",
            tools: registry,
            configuration: try AgentConfiguration(
                maxConcurrentToolCalls: 2
            )
        )

        let response = try await runtime.run("Execute all tools")

        XCTAssertTrue(response.isCompleted)
        XCTAssertEqual(response.actions.count, 3)
        let maximumConcurrentCalls = await tracker.maximum()
        XCTAssertEqual(maximumConcurrentCalls, 2)
    }

    func testRunPreservesToolResultOrder() async throws {
        let registry = ToolRegistry()

        try await registry.register(
            AgentTool(
                name: "slow_tool",
                description: "Slow tool",
                parameters: .object([:])
            ) { _ in
                try await Task.sleep(for: .milliseconds(150))
                return .string("first")
            }
        )

        try await registry.register(
            AgentTool(
                name: "fast_tool",
                description: "Fast tool",
                parameters: .object([:])
            ) { _ in
                try await Task.sleep(for: .milliseconds(10))
                return .string("second")
            }
        )

        let provider = MockLLMProvider(
            responses: [
                ProviderResponse(
                    toolCalls: [
                        ProviderToolCall(id: "1", name: "slow_tool", arguments: "{}"),
                        ProviderToolCall(id: "2", name: "fast_tool", arguments: "{}")
                    ],
                    finishReason: .toolCalls
                ),
                ProviderResponse(text: "Completed", finishReason: .stop)
            ]
        )

        let runtime = AgentRuntime(
            provider: provider,
            model: "test-model",
            tools: registry,
            configuration: try AgentConfiguration(
                maxConcurrentToolCalls: 2
            )
        )

        let response = try await runtime.run("Execute both tools")

        XCTAssertTrue(response.isCompleted)

        let requests = provider.requests()
        let toolMessages = requests[1].messages.filter {
            $0.role == .tool
        }

        XCTAssertEqual(
            toolMessages.map(\.content),
            ["\"first\"", "\"second\""]
        )
    }
    
    func testRunPropagatesCancellation() async throws {
        let registry = ToolRegistry()

        try await registry.register(
            AgentTool(
                name: "slow_tool",
                description: "A tool that waits",
                parameters: .object([:])
            ) { _ in
                try await Task.sleep(for: .seconds(30))
                return .string("completed")
            }
        )

        let provider = MockLLMProvider(
            responses: [
                ProviderResponse(
                    toolCalls: [
                        ProviderToolCall(
                            id: "call-1",
                            name: "slow_tool",
                            arguments: "{}"
                        )
                    ],
                    finishReason: .toolCalls
                )
            ]
        )

        let runtime = AgentRuntime(
            provider: provider,
            model: "test-model",
            tools: registry,
            configuration: try AgentConfiguration()
        )

        let task = Task {
            try await runtime.run("Execute slow tool")
        }

        // Allow the tool execution to begin.
        try await Task.sleep(for: .milliseconds(100))
        task.cancel()

        do {
            _ = try await task.value
            XCTFail("Expected cancellation to propagate.")
        } catch is CancellationError {
            // Expected.
        }
    }
}


private actor ConcurrencyTracker {
    private var active = 0
    private var maximumActive = 0

    func begin() {
        active += 1
        maximumActive = max(maximumActive, active)
    }

    func end() {
        active -= 1
    }

    func maximum() -> Int {
        maximumActive
    }
}
