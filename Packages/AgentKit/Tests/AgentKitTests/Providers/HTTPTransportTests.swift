//
//  HTTPTransportTests.swift
//  AgentKit
//
//  Created by Ajay S on 27/11/26.
//

import XCTest
@testable import AgentKit

final class HTTPTransportTests: XCTestCase {

    func testSendReturnsHTTPResponse() async throws {
        MockURLProtocol.responseHandler = { request in
            (
                HTTPURLResponse(
                    url: request.url!,
                    statusCode: 200,
                    httpVersion: nil,
                    headerFields: ["Content-Type": "application/json"]
                )!,
                Data(#"{"success":true}"#.utf8)
            )
        }

        let transport = makeTransport()

        let response = try await transport.send(
            makeRequest()
        )

        XCTAssertEqual(response.statusCode, 200)
        XCTAssertEqual(response.body, Data(#"{"success":true}"#.utf8))
    }

    // MARK: - Helpers

    private func makeTransport() -> HTTPTransport {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [MockURLProtocol.self]

        return HTTPTransport(
            session: URLSession(configuration: configuration)
        )
    }

    private func makeRequest() -> URLRequest {
        URLRequest(
            url: URL(string: "https://example.com/test")!
        )
    }
}
