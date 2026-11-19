//
//  ProviderRequest.swift
//  AgentKit
//
//  Created by Ajay S on 19/11/26.
//

import Foundation

/// Represents a model-independent request to an LLM provider.
public struct ProviderRequest: Sendable, Equatable {

    /// Identifies the requested model.
    public let model: String

    /// Conversation history supplied to the provider.
    public let messages: [ProviderMessage]

    /// Tools available to the model.
    public let tools: [ProviderToolDefinition]

    /// Maximum number of tokens to generate.
    public let maxOutputTokens: Int?

    /// Controls response randomness.
    public let temperature: Double?

    public init(
        model: String,
        messages: [ProviderMessage],
        tools: [ProviderToolDefinition] = [],
        maxOutputTokens: Int? = nil,
        temperature: Double? = nil
    ) {
        self.model = model
        self.messages = messages
        self.tools = tools
        self.maxOutputTokens = maxOutputTokens
        self.temperature = temperature
    }
}

