//
//  ChatCompletionsProviderTests.swift
//  AgentKit
//
//  Created by Ajay S on 27/11/26.
//

import XCTest
@testable import AgentKit

final class ChatCompletionsProviderTests: XCTestCase {

    func testGenerateSendsCorrectRequestAndDecodesResponse() async throws {
        let responseJSON = """
        {
            "choices": [
                {
                    "message": {
                        "role": "assistant",
                        "content": "AgentKit works"
                    },
                    "finish_reason": "stop"
                }
            ]
        }
        """

        MockURLProtocol.responseHandler = { request in
            XCTAssertEqual(request.httpMethod, "POST")
            XCTAssertEqual(
                request.url?.absoluteString,
                "https://example.com/v1/chat/completions"
            )
            XCTAssertEqual(
                request.value(forHTTPHeaderField: "Authorization"),
                "Bearer test-token"
            )

            return (
                HTTPURLResponse(
                    url: request.url!,
                    statusCode: 200,
                    httpVersion: nil,
                    headerFields: ["Content-Type": "application/json"]
                )!,
                Data(responseJSON.utf8)
            )
        }

        let provider = makeProvider(
            authentication: .bearerToken("test-token")
        )

        let response = try await provider.generate(
            request: ProviderRequest(
                model: "test-model",
                messages: [
                    ProviderMessage(role: .user, content: "Hello")
                ]
            )
        )

        XCTAssertEqual(response.text, "AgentKit works")
        XCTAssertEqual(response.finishReason, .stop)
    }

    func testGenerateMapsAuthenticationError() async throws {
        try await assertAPIError(
            statusCode: 401,
            message: "Unauthorized"
        )
    }

    func testGenerateMapsRateLimitError() async throws {
        try await assertAPIError(
            statusCode: 429,
            message: "Rate limit exceeded"
        )
    }

    func testGenerateMapsServerError() async throws {
        try await assertAPIError(
            statusCode: 500,
            message: "Internal server error"
        )
    }

    // MARK: - Helpers

    private func makeProvider(
        authentication: ProviderAuthentication = .none
    ) -> ChatCompletionsProvider {
        let configuration = try! ProviderConfiguration(
            baseURL: URL(string: "https://example.com/v1")!,
            authentication: authentication
        )

        let sessionConfiguration = URLSessionConfiguration.ephemeral
        sessionConfiguration.protocolClasses = [MockURLProtocol.self]

        let session = URLSession(configuration: sessionConfiguration)

        return ChatCompletionsProvider(
            configuration: configuration,
            transport: HTTPTransport(session: session)
        )
    }

    private func assertAPIError(
        statusCode: Int,
        message: String
    ) async throws {
        let responseJSON = """
        {
            "error": {
                "message": "\(message)",
                "type": "test_error",
                "code": "test_code"
            }
        }
        """

        MockURLProtocol.responseHandler = { request in
            (
                HTTPURLResponse(
                    url: request.url!,
                    statusCode: statusCode,
                    httpVersion: nil,
                    headerFields: nil
                )!,
                Data(responseJSON.utf8)
            )
        }

        let provider = makeProvider()

        do {
            _ = try await provider.generate(
                request: ProviderRequest(
                    model: "test-model",
                    messages: [
                        ProviderMessage(role: .user, content: "Hello")
                    ]
                )
            )

            XCTFail("Expected API error")
        } catch let error as ProviderError {
            XCTAssertEqual(
                error,
                .apiError(
                    statusCode: statusCode,
                    message: message,
                    type: "test_error",
                    code: "test_code"
                )
            )
        }
    }
}
