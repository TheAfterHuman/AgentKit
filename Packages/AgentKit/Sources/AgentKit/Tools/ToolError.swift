//
//  ToolError.swift
//  AgentKit
//
//  Created by Ajay S on 30/11/26.
//

import Foundation

public enum ToolError: Error, Sendable, Equatable {
    case duplicateTool(String)
    case unknownTool(String)
    case invalidArguments(String)
    case executionFailed(String)
    case invalidDefinition(String)
}

