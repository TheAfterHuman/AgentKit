//
//  ProviderStreamEvent.swift
//  AgentKit
//
//  Created by Ajay S on 19/11/26.
//
import Foundation

/// Represents an incremental event emitted by an LLM provider.
public enum ProviderStreamEvent: Sendable, Equatable {
    case textDelta(String)
    case toolCallDelta(ProviderToolCallDelta)
    case completed(ProviderResponse.FinishReason)
}

/// Represents a partial update to a tool call during streaming.
public struct ProviderToolCallDelta: Sendable, Equatable {
    public let index: Int
    public let id: String?
    public let name: String?
    public let arguments: String?

    public init(
        index: Int,
        id: String? = nil,
        name: String? = nil,
        arguments: String? = nil
    ) {
        self.index = index
        self.id = id
        self.name = name
        self.arguments = arguments
    }
}
