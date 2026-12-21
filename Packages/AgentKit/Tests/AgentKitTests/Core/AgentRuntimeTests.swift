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
        let tool = try DeveloperTool(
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
    
    func testRunRecordsMalformedToolArguments() async throws {
        let registry = ToolRegistry()

        try await registry.register(
            DeveloperTool(
                name: "get_balance",
                description: "Gets account balance",
                parameters: .object([:])
            ) { _ in
                .number(1500)
            }
        )

        let provider = MockLLMProvider(
            responses: [
                ProviderResponse(
                    toolCalls: [
                        ProviderToolCall(
                            id: "call-1",
                            name: "get_balance",
                            arguments: "{invalid-json"
                        )
                    ],
                    finishReason: .toolCalls
                ),
                ProviderResponse(
                    text: "I couldn't process that request.",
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

        let response = try await runtime.run("Get my balance")

        XCTAssertTrue(response.isCompleted)
        XCTAssertEqual(response.iterations, 2)
        XCTAssertEqual(response.actions.count, 1)
        XCTAssertEqual(response.actions.first?.status, .failure)
        XCTAssertNotNil(response.actions.first?.errorMessage)

        let requests = provider.requests()
        let toolMessages = requests[1].messages.filter {
            $0.role == .tool
        }

        XCTAssertEqual(toolMessages.count, 1)
        XCTAssertTrue(toolMessages[0].content.contains("error"))
    }

    
    func testRunRespectsMaxConcurrentToolCalls() async throws {
        let tracker = ConcurrencyTracker()

        let registry = ToolRegistry()

        for name in ["tool_a", "tool_b", "tool_c"] {
            try await registry.register(
                DeveloperTool(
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
            DeveloperTool(
                name: "slow_tool",
                description: "Slow tool",
                parameters: .object([:])
            ) { _ in
                try await Task.sleep(for: .milliseconds(150))
                return .string("first")
            }
        )

        try await registry.register(
            DeveloperTool(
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
            DeveloperTool(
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
    
    func testRunPropagatesProviderFailure() async throws {
        let provider = MockLLMProvider(responses: [])

        let runtime = AgentRuntime(
            provider: provider,
            model: "test-model",
            tools: nil,
            configuration: try AgentConfiguration()
        )

        do {
            _ = try await runtime.run("Say hello")
            XCTFail("Expected provider failure.")
        } catch let error as AgentError {
            guard case .providerError(let message) = error else {
                return XCTFail("Unexpected AgentError: \(error)")
            }

            XCTAssertEqual(message, "No mock response available.")
        }
    }
    
    func testRunRecordsMixedToolExecutionResults() async throws {
        let registry = ToolRegistry()

        try await registry.register(
            DeveloperTool(
                name: "successful_tool",
                description: "A tool that succeeds",
                parameters: .object([:])
            ) { _ in
                .string("success")
            }
        )

        try await registry.register(
            DeveloperTool(
                name: "failing_tool",
                description: "A tool that fails",
                parameters: .object([:])
            ) { _ in
                throw ToolError.executionFailed("Simulated failure")
            }
        )

        let provider = MockLLMProvider(
            responses: [
                ProviderResponse(
                    toolCalls: [
                        ProviderToolCall(
                            id: "call-1",
                            name: "successful_tool",
                            arguments: "{}"
                        ),
                        ProviderToolCall(
                            id: "call-2",
                            name: "failing_tool",
                            arguments: "{}"
                        )
                    ],
                    finishReason: .toolCalls
                ),
                ProviderResponse(
                    text: "One tool succeeded and one failed.",
                    finishReason: .stop
                )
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

        let response = try await runtime.run("Run both tools")

        XCTAssertTrue(response.isCompleted)
        XCTAssertEqual(response.iterations, 2)
        XCTAssertEqual(response.actions.count, 2)

        XCTAssertEqual(response.actions[0].status, .success)
        XCTAssertEqual(response.actions[1].status, .failure)

        XCTAssertEqual(
            response.actions[1].errorMessage,
            "executionFailed(\"Simulated failure\")"
        )

        let requests = provider.requests()
        let toolMessages = requests[1].messages.filter {
            $0.role == .tool
        }

        XCTAssertEqual(toolMessages.count, 2)
        XCTAssertEqual(toolMessages[0].toolCallID, "call-1")
        XCTAssertEqual(toolMessages[1].toolCallID, "call-2")
    }
    
    func testRunPropagatesCancellationToConcurrentTools() async throws {
        let tracker = ConcurrentCancellationTracker()
        let registry = ToolRegistry()

        for name in ["tool_a", "tool_b"] {
            try await registry.register(
                DeveloperTool(
                    name: name,
                    description: "A slow tool",
                    parameters: .object([:])
                ) { _ in
                    await tracker.markStarted()

                    do {
                        try await Task.sleep(for: .seconds(30))
                        return .string("completed")
                    } catch is CancellationError {
                        await tracker.markCancelled()
                        throw CancellationError()
                    }
                }
            )
        }

        let provider = MockLLMProvider(
            responses: [
                ProviderResponse(
                    toolCalls: [
                        ProviderToolCall(id: "1", name: "tool_a", arguments: "{}"),
                        ProviderToolCall(id: "2", name: "tool_b", arguments: "{}")
                    ],
                    finishReason: .toolCalls
                )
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

        let task = Task {
            try await runtime.run("Execute both tools")
        }

        var bothStarted = false

        for _ in 0..<100 {
            if await tracker.startedCount() == 2 {
                bothStarted = true
                break
            }

            try await Task.sleep(for: .milliseconds(10))
        }

        guard bothStarted else {
            task.cancel()
            _ = try? await task.value
            XCTFail("Both tools should have started.")
            return
        }

        task.cancel()

        do {
            _ = try await task.value
            XCTFail("Expected cancellation.")
        } catch is CancellationError {
            // Expected.
        }

        let cancelledCount = await tracker.cancelledCount()
        XCTAssertEqual(cancelledCount, 2)
    }
    
    func testRunExecutesToolsOnFinalAllowedIteration() async throws {
        let registry = ToolRegistry()

        try await registry.register(
            DeveloperTool(
                name: "final_tool",
                description: "A test tool",
                parameters: .object([:])
            ) { _ in
                .string("executed")
            }
        )

        let provider = MockLLMProvider(
            responses: [
                ProviderResponse(
                    text: "Executing final tool",
                    toolCalls: [
                        ProviderToolCall(
                            id: "call-1",
                            name: "final_tool",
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
            configuration: try AgentConfiguration(maxIterations: 1)
        )

        let response = try await runtime.run("Execute the tool")

        XCTAssertFalse(response.isCompleted)
        XCTAssertEqual(response.iterations, 1)
        XCTAssertEqual(response.actions.count, 1)
        XCTAssertEqual(response.actions.first?.status, .success)
        XCTAssertEqual(provider.requests().count, 1)
    }
    
    func testRunHandlesEmptyProviderResponse() async throws {
        let provider = MockLLMProvider(
            response: ProviderResponse(
                text: nil,
                toolCalls: [],
                finishReason: .unknown
            )
        )

        let runtime = AgentRuntime(
            provider: provider,
            model: "test-model",
            tools: nil,
            configuration: try AgentConfiguration()
        )

        let response = try await runtime.run("Say hello")

        XCTAssertEqual(response.text, "")
        XCTAssertFalse(response.isCompleted)
        XCTAssertEqual(response.iterations, 1)
        XCTAssertTrue(response.actions.isEmpty)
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

private actor ConcurrentCancellationTracker {
    private var started = 0
    private var cancelled = 0

    func markStarted() {
        started += 1
    }

    func markCancelled() {
        cancelled += 1
    }

    func startedCount() -> Int {
        started
    }

    func cancelledCount() -> Int {
        cancelled
    }
}
