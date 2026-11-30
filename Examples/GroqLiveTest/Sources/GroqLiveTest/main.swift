// The Swift Programming Language
// https://docs.swift.org/swift-book

import Foundation
import AgentKit

@main
struct GroqLiveTest {

    static func main() async throws {
        try await testTextGeneration()
        try await testToolCalling()
        try await testTextStreaming()
        try await testToolCallStreaming()
    }

    // MARK: - Live Tests

    static func testTextGeneration() async throws {

        print("\n--- Groq Text Generation ---")

        let provider = try makeProvider()

        let response = try await provider.generate(
            request: ProviderRequest(
                model: "qwen/qwen3.8-27b",
                messages: [
                    ProviderMessage(
                        role: .user,
                        content: "Reply with exactly: AgentKit connection successful"
                    )
                ]
            )
        )

        print("Response: \(response.text ?? "No text returned")")
        print("Finish reason: \(response.finishReason)")
    }

    static func testToolCalling() async throws {

        print("\n--- Groq Tool Calling ---")

        let provider = try makeProvider()

        let response = try await provider.generate(
            request: makeToolRequest()
        )

        print("Text: \(response.text ?? "nil")")
        print("Finish reason: \(response.finishReason)")
        print("Tool calls: \(response.toolCalls.count)")

        for toolCall in response.toolCalls {
            print("Tool ID: \(toolCall.id)")
            print("Tool name: \(toolCall.name)")
            print("Arguments: \(toolCall.arguments)")
        }
    }

    // MARK: - Streaming Tests

    static func testTextStreaming() async throws {

        print("\n--- Groq Text Streaming ---")

        let provider = try makeProvider()

        let request = ProviderRequest(
            model: "qwen/qwen3.8-27b",
            messages: [
                ProviderMessage(
                    role: .user,
                    content: "Explain what an iOS SDK is in three short sentences."
                )
            ]
        )

        var receivedText = false

        for try await event in provider.stream(request: request) {

            switch event {

            case .textDelta(let choiceIndex, let text):
                receivedText = true
                print("[Choice \(choiceIndex)] \(text)", terminator: "")
                fflush(stdout)

            case .toolCallDelta:
                break

            case .completed(let choiceIndex, let reason):
                print("\nChoice \(choiceIndex) completed: \(reason)")
            }
        }

        guard receivedText else {
            throw AgentError.providerError(
                "Groq streaming returned no text."
            )
        }

        print("\nText streaming successful.")
    }

    static func testToolCallStreaming() async throws {

        print("\n--- Groq Tool-Call Streaming ---")

        let provider = try makeProvider()

        var receivedToolCall = false

        for try await event in provider.stream(
            request: makeToolRequest()
        ) {

            switch event {

            case .textDelta(let choiceIndex, let text):
                print("[Choice \(choiceIndex)] Text: \(text)")

            case .toolCallDelta(let choiceIndex, let delta):
                receivedToolCall = true

                print(
                    "[Choice \(choiceIndex)] Tool index: \(delta.index)"
                )

                if let id = delta.id {
                    print("Tool ID: \(id)")
                }

                if let name = delta.name {
                    print("Tool name: \(name)")
                }

                if let arguments = delta.arguments {
                    print("Arguments fragment: \(arguments)")
                }

            case .completed(let choiceIndex, let reason):
                print("Choice \(choiceIndex) completed: \(reason)")
            }
        }

        guard receivedToolCall else {
            throw AgentError.providerError(
                "Groq streaming returned no tool-call deltas."
            )
        }

        print("Tool-call streaming successful.")
    }

    // MARK: - Shared Tool Request

    static func makeToolRequest() -> ProviderRequest {

        ProviderRequest(
            model: "qwen/qwen3.8-27b",
            messages: [
                ProviderMessage(
                    role: .user,
                    content: "Calculate 17 + 25 using the add_numbers tool."
                )
            ],
            tools: [
                ProviderToolDefinition(
                    name: "add_numbers",
                    description: "Adds two integers.",
                    parameters: [
                        "type": .string("object"),
                        "properties": .object([
                            "a": .object([
                                "type": .string("integer")
                            ]),
                            "b": .object([
                                "type": .string("integer")
                            ])
                        ]),
                        "required": .array([
                            .string("a"),
                            .string("b")
                        ])
                    ]
                )
            ]
        )
    }

    // MARK: - Provider Setup

    static func makeProvider() throws -> ChatCompletionsProvider {

        guard let apiKey = ProcessInfo.processInfo
            .environment["GROQ_API_KEY"],
              !apiKey.isEmpty else {

            throw AgentError.invalidConfiguration(
                "GROQ_API_KEY environment variable is missing."
            )
        }

        let configuration = try ProviderConfiguration(
            baseURL: URL(
                string: "https://api.groq.com/openai/v1"
            )!,
            authentication: .bearerToken(apiKey)
        )

        return ChatCompletionsProvider(
            configuration: configuration
        )
    }
}


