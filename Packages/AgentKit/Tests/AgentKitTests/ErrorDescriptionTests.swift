//
//  ErrorDescriptionTests.swift
//  AgentKit
//
//  Created by Ajay S on 04/12/26.
//

import XCTest
@testable import AgentKit

final class ErrorDescriptionTests: XCTestCase {

    func testProviderAPIErrorDescription() {
        let error = ProviderError.apiError(
            statusCode: 400,
            message: "Invalid tool call",
            type: "invalid_request_error",
            code: "tool_use_failed"
        )

        XCTAssertEqual(
            error.localizedDescription,
            "Provider API error (HTTP 400): Invalid tool call [invalid_request_error] [tool_use_failed]"
        )
    }

    func testAgentErrorDescription() {
        let error = AgentError.toolNotFound("add_numbers")

        XCTAssertEqual(
            error.localizedDescription,
            "Tool 'add_numbers' was not found in the registry."
        )
    }
}
