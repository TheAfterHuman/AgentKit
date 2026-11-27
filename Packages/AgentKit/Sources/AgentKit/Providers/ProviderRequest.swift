//
//  ProviderRequest.swift
//  AgentKit
//
//  Created by Ajay S on 19/11/26.
//

import Foundation

/// Represents a model-independent request to an LLM provider.
public struct ProviderRequest: Sendable, Equatable {
    public let model: String
    public let messages: [ProviderMessage]
    public let tools: [ProviderToolDefinition]
    public let maxOutputTokens: Int?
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

