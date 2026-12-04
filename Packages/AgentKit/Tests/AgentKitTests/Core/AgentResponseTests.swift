//
//  AgentResponseTests.swift
//  AgentKit
//
//  Created by Ajay S on 04/12/26.
//

import Testing
@testable import AgentKit

struct AgentResponseTests {

    @Test
    func initializesCompletedResponse() {
        let response = AgentResponse(
            text: "Product added to cart.",
            isCompleted: true,
            iterations: 3,
            actions: []
        )

        #expect(response.text == "Product added to cart.")
        #expect(response.isCompleted)
        #expect(response.iterations == 3)
        #expect(response.actions.isEmpty)
    }

    @Test
    func initializesIncompleteResponse() {
        let response = AgentResponse(
            text: "Unable to complete the request.",
            isCompleted: false,
            iterations: 2,
            actions: []
        )

        #expect(!response.isCompleted)
    }

    @Test
    func preservesActionResults() {
        let action = ActionResult(
            actionName: "add_to_cart",
            executionSource: .developerTool,
            status: .success
        )

        let response = AgentResponse(
            text: "Product added.",
            isCompleted: true,
            iterations: 2,
            actions: [action]
        )

        #expect(response.actions.count == 1)
        #expect(response.actions[0] == action)
    }

    @Test
    func identicalResponsesAreEqual() {
        let first = AgentResponse(
            text: "Done.",
            isCompleted: true,
            iterations: 1,
            actions: []
        )

        let second = AgentResponse(
            text: "Done.",
            isCompleted: true,
            iterations: 1,
            actions: []
        )

        #expect(first == second)
    }
}
