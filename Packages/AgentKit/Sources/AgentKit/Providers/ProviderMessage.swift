//
//  ProviderMessage.swift
//  AgentKit
//
//  Created by Ajay S on 19/11/26.
//
import Foundation

/// Represents a message exchanged between AgentKit and an LLM provider.
public struct ProviderMessage: Sendable, Equatable {
    public enum Role: String, Sendable, Codable {
        case system
        case developer
        case user
        case assistant
        case tool
    }

    public let role: Role
    public let content: String
    public let toolCallID: String?
    public let toolName: String?
    public let toolCalls: [ProviderToolCall]

    public init(
        role: Role,
        content: String,
        toolCallID: String? = nil,
        toolName: String? = nil,
        toolCalls: [ProviderToolCall] = []
    ) {
        self.role = role
        self.content = content
        self.toolCallID = toolCallID
        self.toolName = toolName
        self.toolCalls = toolCalls
    }
}
