//
//  ActionResult.swift
//  AgentKit
//
//  Created by Ajay S on 04/12/26.
//

import Foundation

public struct ActionResult: Sendable, Equatable {

    public enum ExecutionSource: Sendable, Equatable {
        case developerTool
        case agentKitCapability
    }

    public enum Status: Sendable, Equatable {
        case success
        case failure
    }

    public let actionName: String
    public let executionSource: ExecutionSource
    public let status: Status
    public let errorMessage: String?

    public init(
        actionName: String,
        executionSource: ExecutionSource,
        status: Status,
        errorMessage: String? = nil
    ) {
        self.actionName = actionName
        self.executionSource = executionSource
        self.status = status
        self.errorMessage = errorMessage
    }
}
