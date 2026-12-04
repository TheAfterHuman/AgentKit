//
//  AgentTests.swift
//  AgentKit
//
//  Created by Ajay S on 04/12/26.
//

import XCTest
@testable import AgentKit

final class AgentTests: XCTestCase {

    func testAgentInitializesWithDefaultConfiguration() async throws {
        let provider = MockLLMProvider(
            response: ProviderResponse(
                text: "Hello!",
                finishReason: .stop
            )
        )

        let agent = try Agent(
            provider: provider,
            model: "test-model"
        )

        let response = try await agent.run("Say hello")

        XCTAssertEqual(response.text, "Hello!")
        XCTAssertTrue(response.isCompleted)
    }

    func testAgentInitializesWithCustomConfiguration() async throws {
        let provider = MockLLMProvider(
            response: ProviderResponse(
                text: "Completed",
                finishReason: .stop
            )
        )

        let configuration = try AgentConfiguration(
            maxIterations: 5,
            systemPrompt: "You are a helpful assistant.",
            maxConcurrentToolCalls: 2
        )

        let agent = try Agent(
            provider: provider,
            model: "test-model",
            configuration: configuration
        )

        let response = try await agent.run("Complete this task")

        XCTAssertEqual(response.text, "Completed")

        let requests = provider.requests()
        XCTAssertEqual(requests.first?.messages.first?.role, .system)
        XCTAssertEqual(
            requests.first?.messages.first?.content,
            "You are a helpful assistant."
        )
    }

    func testAgentRunsWithoutToolRegistry() async throws {
        let provider = MockLLMProvider(
            response: ProviderResponse(
                text: "No tools required.",
                finishReason: .stop
            )
        )

        let agent = try Agent(
            provider: provider,
            model: "test-model",
            tools: nil
        )

        let response = try await agent.run("Answer without tools")

        XCTAssertEqual(response.text, "No tools required.")
        XCTAssertTrue(response.isCompleted)
        XCTAssertTrue(response.actions.isEmpty)

        let requests = provider.requests()
        XCTAssertTrue(requests.first?.tools.isEmpty ?? false)
    }
}

