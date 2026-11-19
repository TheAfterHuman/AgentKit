//
//  LLMProvider.swift
//  AgentKit
//
//  Created by Ajay S on 19/11/26.
//

import Foundation

/// Defines the interface for integrating LLM providers with AgentKit.
public protocol LLMProvider: Sendable {

    /// Generates a complete response for the supplied request.
    func generate(
        request: ProviderRequest
    ) async throws -> ProviderResponse

    /// Streams a response incrementally from the provider.
    func stream(
        request: ProviderRequest
    ) -> AsyncThrowingStream<ProviderStreamEvent, Error>
}

