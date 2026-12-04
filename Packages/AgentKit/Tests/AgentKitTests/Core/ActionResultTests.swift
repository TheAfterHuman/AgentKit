//
//  ActionResultTests.swift
//  AgentKit
//
//  Created by Ajay S on 04/12/26.
//

import Testing
@testable import AgentKit

struct ActionResultTests {

    @Test
    func successfulDeveloperToolAction() {
        let result = ActionResult(
            actionName: "add_to_cart",
            executionSource: .developerTool,
            status: .success
        )

        #expect(result.actionName == "add_to_cart")
        #expect(result.status == .success)
        #expect(result.errorMessage == nil)
    }

    @Test
    func failedAgentKitCapabilityAction() {
        let result = ActionResult(
            actionName: "navigate_to_cart",
            executionSource: .agentKitCapability,
            status: .failure,
            errorMessage: "Unable to identify cart button."
        )

        #expect(result.status == .failure)
        #expect(result.errorMessage == "Unable to identify cart button.")
    }

    @Test
    func identicalResultsAreEqual() {
        let first = ActionResult(
            actionName: "get_balance",
            executionSource: .developerTool,
            status: .success
        )

        let second = ActionResult(
            actionName: "get_balance",
            executionSource: .developerTool,
            status: .success
        )

        #expect(first == second)
    }
}

