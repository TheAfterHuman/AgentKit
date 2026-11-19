//
//  MockLLMProvider.swift
//  AgentKit
//
//  Created by Ajay S on 19/11/26.
//
import Foundation
@testable import AgentKit

struct MockLLMProvider: LLMProvider {
    var response: ProviderResponse

    func generate(
        request: ProviderRequest
    ) async throws -> ProviderResponse {
        response
    }

    func stream(
        request: ProviderRequest
    ) -> AsyncThrowingStream<ProviderStreamEvent, Error> {
        AsyncThrowingStream { continuation in
            continuation.yield(.textDelta(response.text ?? ""))
            continuation.yield(.completed(response.finishReason))
            continuation.finish()
        }
    }
}
