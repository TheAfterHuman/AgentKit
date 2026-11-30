//
//  ProviderStreamEvent.swift
//  AgentKit
//
//  Created by Ajay S on 19/11/26.
//

import Foundation

public enum ProviderStreamEvent: Sendable, Equatable {
    case textDelta(choiceIndex: Int, text: String)
    case toolCallDelta(
        choiceIndex: Int,
        delta: ProviderToolCallDelta
    )
    case completed(
        choiceIndex: Int,
        reason: ProviderResponse.FinishReason
    )
}

public struct ProviderToolCallDelta: Sendable, Equatable {
    /// Identifies the tool call within a response choice.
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
