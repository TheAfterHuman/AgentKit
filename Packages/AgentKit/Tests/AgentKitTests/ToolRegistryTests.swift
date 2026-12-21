//
//  ToolRegistryTests.swift
//  AgentKit
//
//  Created by Ajay S on 30/11/26.
//

import Foundation
import Testing
@testable import AgentKit

@Suite("Tool Registry Tests")
struct ToolRegistryTests {

    @Test
    func testRegisterTool() async throws {
        let registry = ToolRegistry()
        let tool = try makeTool(name: "get_balance")

        try await registry.register(tool)

        let registeredTool = try await registry.tool(named: "get_balance")

        #expect(registeredTool.name == "get_balance")
    }

    @Test
    func testRejectDuplicateToolRegistration() async throws {
        let registry = ToolRegistry()
        let tool = try makeTool(name: "get_balance")

        try await registry.register(tool)

        do {
            try await registry.register(tool)
            Issue.record("Expected duplicate tool error.")
        } catch let error as ToolError {
            #expect(error == .duplicateTool("get_balance"))
        }
    }

    @Test
    func testLookupUnknownTool() async throws {
        let registry = ToolRegistry()

        do {
            _ = try await registry.tool(named: "unknown_tool")
            Issue.record("Expected unknown tool error.")
        } catch let error as ToolError {
            #expect(error == .unknownTool("unknown_tool"))
        }
    }

    @Test
    func testAllToolsReturnsRegisteredTools() async throws {
        let registry = ToolRegistry()

        try await registry.register(makeTool(name: "get_balance"))
        try await registry.register(makeTool(name: "get_profile"))

        let tools = await registry.allTools()
        let names = Set(tools.map(\.name))

        #expect(tools.count == 2)
        #expect(names == ["get_balance", "get_profile"])
    }

    @Test
    func testExecuteToolSuccessfully() async throws {
        let registry = ToolRegistry()

        let tool = try DeveloperTool(
            name: "add_numbers",
            description: "Adds two numbers",
            parameters: .object([:])
        ) { arguments in
            guard case .integer(let a)? = arguments["a"],
                  case .integer(let b)? = arguments["b"] else {
                throw ToolError.invalidArguments("Expected integers.")
            }

            return .integer(a + b)
        }

        try await registry.register(tool)

        let result = try await registry.execute(
            name: "add_numbers",
            arguments: [
                "a": .integer(17),
                "b": .integer(25)
            ]
        )

        #expect(result == .integer(42))
    }

    @Test
    func testExecuteUnknownTool() async throws {
        let registry = ToolRegistry()

        do {
            _ = try await registry.execute(
                name: "unknown_tool",
                arguments: [:]
            )
            Issue.record("Expected unknown tool error.")
        } catch let error as ToolError {
            #expect(error == .unknownTool("unknown_tool"))
        }
    }

    @Test
    func testToolExecutionFailure() async throws {
        let registry = ToolRegistry()

        let tool = try DeveloperTool(
            name: "failing_tool",
            description: "A tool that fails",
            parameters: .object([:])
        ) { _ in
            throw TestError.expectedFailure
        }

        try await registry.register(tool)

        do {
            _ = try await registry.execute(
                name: "failing_tool",
                arguments: [:]
            )
            Issue.record("Expected tool execution failure.")
        } catch let error as ToolError {
            guard case .executionFailed = error else {
                Issue.record("Expected executionFailed error.")
                return
            }
        }
    }

    private func makeTool(name: String) throws -> DeveloperTool {
        try DeveloperTool(
            name: name,
            description: "Test tool",
            parameters: .object([:])
        ) { _ in
            .null
        }
    }

    private enum TestError: Error {
        case expectedFailure
    }
}

