// The Swift Programming Language
// https://docs.swift.org/swift-book

import Foundation
import AgentKit

@main
struct GroqLiveTest {
    static func main() async throws {
        guard let apiKey = ProcessInfo.processInfo
            .environment["GROQ_API_KEY"],
              !apiKey.isEmpty else {
            fatalError("GROQ_API_KEY environment variable is missing.")
        }

        let configuration = try ProviderConfiguration(
            baseURL: URL(
                string: "https://api.groq.com/openai/v1"
            )!,
            authentication: .bearerToken(apiKey)
        )

        let provider = ChatCompletionsProvider(configuration: configuration)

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
}
