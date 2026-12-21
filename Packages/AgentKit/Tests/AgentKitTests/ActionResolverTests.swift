//
//  ActionResolverTests.swift
//  AgentKit
//
//  Created by Ajay S on 21/12/26.
//

import XCTest
@testable import AgentKit

final class ActionResolverTests: XCTestCase {

    func testResolveRegisteredDeveloperTool() async throws {
        let registry = ToolRegistry()

        let tool = try DeveloperTool(
            name: "get_balance",
            description: "Gets account balance",
            parameters: .object([:])
        ) { _ in
            .string("1000")
        }

        try await registry.register(tool)

        let resolver = ActionResolver(tools: registry)
        let action = try await resolver.resolve(named: "get_balance")

        XCTAssertEqual(action.name, "get_balance")
        XCTAssertEqual(action.executionSource, .developerTool)

        let result = try await action.execute(arguments: [:])
        XCTAssertEqual(result, .string("1000"))
    }

    func testResolveUnknownActionThrowsError() async throws {
        let resolver = ActionResolver(tools: ToolRegistry())

        do {
            _ = try await resolver.resolve(named: "missing_tool")
            XCTFail("Expected unknownTool error")
        } catch let error as ToolError {
            XCTAssertEqual(error, .unknownTool("missing_tool"))
        }
    }

    func testAllActionsReturnsRegisteredDeveloperTools() async throws {
        let registry = ToolRegistry()

        let tool = try DeveloperTool(
            name: "get_balance",
            description: "Gets account balance",
            parameters: .object([:])
        ) { _ in
            .string("1000")
        }

        try await registry.register(tool)

        let resolver = ActionResolver(tools: registry)
        let actions = await resolver.allActions()

        XCTAssertEqual(actions.count, 1)
        XCTAssertEqual(actions.first?.name, "get_balance")
        XCTAssertEqual(
            actions.first?.executionSource,
            .developerTool
        )
    }

    func testAllActionsReturnsEmptyWhenNoToolsOrCapabilitiesExist() async {
        let resolver = ActionResolver()
        let actions = await resolver.allActions()

        XCTAssertTrue(actions.isEmpty)
    }
}
