//
//  MockLLMProvider.swift
//  AgentKit
//
//  Created by Ajay S on 19/11/26.
//

import Foundation
@testable import AgentKit

final class MockLLMProvider: LLMProvider, @unchecked Sendable {
    private let lock = NSLock()
    private var responses: [ProviderResponse]
    private var recordedRequests: [ProviderRequest] = []

    init(response: ProviderResponse) {
        self.responses = [response]
    }

    init(responses: [ProviderResponse]) {
        self.responses = responses
    }

    func generate(
        request: ProviderRequest
    ) async throws -> ProviderResponse {
        try takeNextResponse(for: request)
    }

    func stream(
        request: ProviderRequest
    ) -> AsyncThrowingStream<ProviderStreamEvent, Error> {
        let response = lock.withLock {
            responses.first
        }

        return AsyncThrowingStream { continuation in
            continuation.yield(
                .textDelta(
                    choiceIndex: 0,
                    text: response?.text ?? ""
                )
            )

            continuation.yield(
                .completed(
                    choiceIndex: 0,
                    reason: response?.finishReason ?? .stop
                )
            )

            continuation.finish()
        }
    }

    func requests() -> [ProviderRequest] {
        lock.withLock {
            recordedRequests
        }
    }

    private func takeNextResponse(
        for request: ProviderRequest
    ) throws -> ProviderResponse {
        try lock.withLock {
            recordedRequests.append(request)

            guard !responses.isEmpty else {
                throw AgentError.providerError(
                    "No mock response available."
                )
            }

            return responses.removeFirst()
        }
    }
}
