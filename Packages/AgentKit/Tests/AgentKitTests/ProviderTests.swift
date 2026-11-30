//
//  ProviderTests.swift
//  AgentKit
//
//  Created by Ajay S on 19/11/26.
//
import Foundation
import Testing
@testable import AgentKit

struct ProviderTests {

    @Test
    func generateReturnsProviderResponse() async throws {
        let expected = ProviderResponse(
            text: "Hello from mock provider",
            finishReason: .stop
        )
        let provider = MockLLMProvider(response: expected)

        let request = ProviderRequest(
            model: "test-model",
            messages: [
                ProviderMessage(role: .user, content: "Hello")
            ]
        )

        let actual = try await provider.generate(request: request)

        #expect(actual == expected)
    }

    @Test
    func streamEmitsTextAndCompletion() async throws {
        let provider = MockLLMProvider(
            response: ProviderResponse(
                text: "Hello",
                finishReason: .stop
            )
        )

        let request = ProviderRequest(
            model: "test-model",
            messages: [
                ProviderMessage(role: .user, content: "Hello")
            ]
        )

        var events: [ProviderStreamEvent] = []

        for try await event in provider.stream(request: request) {
            events.append(event)
        }

        #expect(events == [
            .textDelta(choiceIndex: 0, text: "Hello"),
            .completed(choiceIndex: 0, reason: .stop)
        ])
    }
}
