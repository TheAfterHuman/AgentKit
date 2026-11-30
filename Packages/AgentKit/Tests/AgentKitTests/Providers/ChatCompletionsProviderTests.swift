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
    
    func testStreamEmitsTextAndCompletion() async throws {

        let responseBody = """
        data: {"choices":[{"index":0,"delta":{"content":"Hello"},"finish_reason":null}]}

        data: {"choices":[{"index":0,"delta":{},"finish_reason":"stop"}]}

        data: [DONE]

        """

        MockURLProtocol.responseHandler = { request in

            XCTAssertEqual(request.httpMethod, "POST")

            XCTAssertEqual(
                request.url?.absoluteString,
                "https://example.com/v1/chat/completions"
            )

            let body = (try? self.readRequestBody(request)) ?? Data()

            let json = (try? JSONSerialization.jsonObject(with: body))
                as? [String: Any]

            XCTAssertEqual(json?["stream"] as? Bool, true)

            return (
                HTTPURLResponse(
                    url: request.url!,
                    statusCode: 200,
                    httpVersion: nil,
                    headerFields: ["Content-Type": "text/event-stream"]
                )!,
                Data(responseBody.utf8)
            )
        }

        let provider = makeProvider()

        let request = ProviderRequest(
            model: "test-model",
            messages: [
                ProviderMessage(role: .user, content: "Hello")
            ]
        )

        var events: [ProviderStreamEvent] = []

        for try await event in provider.stream(request: request) {
            events.append(event)
        }

        XCTAssertEqual(events, [
            .textDelta(choiceIndex: 0, text: "Hello"),
            .completed(choiceIndex: 0, reason: .stop)
        ])
    }
    
    func testStreamEmitsMultipleChoices() async throws {

        let responseBody = """
        data: {"choices":[{"index":0,"delta":{"content":"Hello"},"finish_reason":null},{"index":1,"delta":{"content":"Hi"},"finish_reason":null}]}

        data: {"choices":[{"index":0,"delta":{},"finish_reason":"stop"},{"index":1,"delta":{},"finish_reason":"stop"}]}

        data: [DONE]

        """

        MockURLProtocol.responseHandler = { request in
            (
                HTTPURLResponse(
                    url: request.url!,
                    statusCode: 200,
                    httpVersion: nil,
                    headerFields: ["Content-Type": "text/event-stream"]
                )!,
                Data(responseBody.utf8)
            )
        }

        let provider = makeProvider()

        let request = ProviderRequest(
            model: "test-model",
            messages: [
                ProviderMessage(role: .user, content: "Hello")
            ]
        )

        var events: [ProviderStreamEvent] = []

        for try await event in provider.stream(request: request) {
            events.append(event)
        }

        XCTAssertEqual(events, [
            .textDelta(choiceIndex: 0, text: "Hello"),
            .textDelta(choiceIndex: 1, text: "Hi"),
            .completed(choiceIndex: 0, reason: .stop),
            .completed(choiceIndex: 1, reason: .stop)
        ])
    }
    
    func testStreamMapsHTTPError() async throws {

        let responseBody = """
        {
            "error": {
                "message": "Rate limit exceeded",
                "type": "rate_limit_error",
                "code": "rate_limit"
            }
        }
        """

        MockURLProtocol.responseHandler = { request in
            (
                HTTPURLResponse(
                    url: request.url!,
                    statusCode: 429,
                    httpVersion: nil,
                    headerFields: ["Content-Type": "application/json"]
                )!,
                Data(responseBody.utf8)
            )
        }

        let provider = makeProvider()

        let request = ProviderRequest(
            model: "test-model",
            messages: [
                ProviderMessage(role: .user, content: "Hello")
            ]
        )

        do {
            for try await _ in provider.stream(request: request) {}

            XCTFail("Expected API error")

        } catch let error as ProviderError {
            XCTAssertEqual(
                error,
                .apiError(
                    statusCode: 429,
                    message: "Rate limit exceeded",
                    type: "rate_limit_error",
                    code: "rate_limit"
                )
            )
        }
    }
    
    func testStreamCancellationStopsNetworkLoading() async throws {

        let stopped = expectation(
            description: "Network loading should stop"
        )

        MockURLProtocol.responseHandler = nil

        MockURLProtocol.streamingResponseHandler = { request, mock in

            let response = HTTPURLResponse(
                url: request.url!,
                statusCode: 200,
                httpVersion: nil,
                headerFields: ["Content-Type": "text/event-stream"]
            )!

            mock.send(
                response: response,
                data: Data(
                    "data: {\"choices\":[{\"index\":0,\"delta\":{\"content\":\"Hello\"},\"finish_reason\":null}]}\n\n"
                        .utf8
                )
            )
        }

        MockURLProtocol.stopLoadingHandler = {
            stopped.fulfill()
        }

        defer {
            MockURLProtocol.streamingResponseHandler = nil
            MockURLProtocol.stopLoadingHandler = nil
        }

        let provider = makeProvider()

        let request = ProviderRequest(
            model: "test-model",
            messages: [
                ProviderMessage(role: .user, content: "Hello")
            ]
        )

        let consumerTask = Task {
            for try await _ in provider.stream(request: request) {
                break
            }
        }

        await fulfillment(of: [stopped], timeout: 3.0)

        consumerTask.cancel()
        try await consumerTask.value
    }

    func testStreamCompletesUnknownWhenFinishReasonMissing() async throws {

        let responseBody = """
        data: {"choices":[{"index":0,"delta":{"content":"Hello"},"finish_reason":null}]}

        """ + "\n"

        MockURLProtocol.responseHandler = { request in
            (
                HTTPURLResponse(
                    url: request.url!,
                    statusCode: 200,
                    httpVersion: nil,
                    headerFields: ["Content-Type": "text/event-stream"]
                )!,
                Data(responseBody.utf8)
            )
        }

        let provider = makeProvider()

        let request = ProviderRequest(
            model: "test-model",
            messages: [
                ProviderMessage(role: .user, content: "Hello")
            ]
        )

        var events: [ProviderStreamEvent] = []

        for try await event in provider.stream(request: request) {
            events.append(event)
        }

        XCTAssertEqual(events, [
            .textDelta(choiceIndex: 0, text: "Hello"),
            .completed(choiceIndex: 0, reason: .unknown)
        ])
    }
    
    func testStreamEmitsIncrementalToolCallDeltas() async throws {

        let responseBody = """
        data: {"choices":[{"index":0,"delta":{"tool_calls":[{"index":0,"id":"call_123","function":{"name":"add_numbers","arguments":""}}]},"finish_reason":null}]}

        data: {"choices":[{"index":0,"delta":{"tool_calls":[{"index":0,"function":{"arguments":"{\\"a\\":"}}]},"finish_reason":null}]}

        data: {"choices":[{"index":0,"delta":{"tool_calls":[{"index":0,"function":{"arguments":"17,\\"b\\":25}"}}]},"finish_reason":null}]}

        data: {"choices":[{"index":0,"delta":{},"finish_reason":"tool_calls"}]}

        data: [DONE]

        """

        MockURLProtocol.responseHandler = { request in
            (
                HTTPURLResponse(
                    url: request.url!,
                    statusCode: 200,
                    httpVersion: nil,
                    headerFields: ["Content-Type": "text/event-stream"]
                )!,
                Data(responseBody.utf8)
            )
        }

        let provider = makeProvider()

        let request = ProviderRequest(
            model: "test-model",
            messages: [
                ProviderMessage(role: .user, content: "Add 17 and 25")
            ]
        )

        var events: [ProviderStreamEvent] = []

        for try await event in provider.stream(request: request) {
            events.append(event)
        }

        XCTAssertEqual(events.count, 4)

        XCTAssertEqual(
            events[0],
            .toolCallDelta(
                choiceIndex: 0,
                delta: ProviderToolCallDelta(
                    index: 0,
                    id: "call_123",
                    name: "add_numbers",
                    arguments: ""
                )
            )
        )

        XCTAssertEqual(
            events[1],
            .toolCallDelta(
                choiceIndex: 0,
                delta: ProviderToolCallDelta(
                    index: 0,
                    arguments: "{\"a\":"
                )
            )
        )

        XCTAssertEqual(
            events[2],
            .toolCallDelta(
                choiceIndex: 0,
                delta: ProviderToolCallDelta(
                    index: 0,
                    arguments: "17,\"b\":25}"
                )
            )
        )

        XCTAssertEqual(
            events[3],
            .completed(
                choiceIndex: 0,
                reason: .toolCalls
            )
        )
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
    
    func testStreamPropagatesNetworkFailure() async throws {

        MockURLProtocol.responseHandler = nil

        MockURLProtocol.streamingResponseHandler = { request, mock in

            let response = HTTPURLResponse(
                url: request.url!,
                statusCode: 200,
                httpVersion: nil,
                headerFields: ["Content-Type": "text/event-stream"]
            )!

            // Server successfully sends the first event.
            mock.send(
                response: response,
                data: Data(
                    """
                    data: {"choices":[{"index":0,"delta":{"content":"Hello"},"finish_reason":null}]}


                    """.utf8
                )
            )

            // Connection drops before completion.
            DispatchQueue.global().asyncAfter(
                deadline: .now() + .milliseconds(250)
            ) {
                mock.fail(with: URLError(.networkConnectionLost))
            }
        }

        defer {
            MockURLProtocol.streamingResponseHandler = nil
        }

        let provider = makeProvider()

        let request = ProviderRequest(
            model: "test-model",
            messages: [
                ProviderMessage(role: .user, content: "Hello")
            ]
        )

        var receivedText = false

        do {
            for try await event in provider.stream(request: request) {
                if case .textDelta(_, "Hello") = event {
                    receivedText = true
                }
            }

            XCTFail("Expected network failure")

        } catch let error as URLError {
            XCTAssertEqual(error.code, .networkConnectionLost)
        }

        XCTAssertTrue(receivedText, "Expected to receive partial text before failure.")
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
    
    private func readRequestBody(_ request: URLRequest) throws -> Data {
        if let body = request.httpBody {
            return body
        }

        guard let stream = request.httpBodyStream else {
            throw ProviderError.invalidRequest("Request body is missing.")
        }

        stream.open()
        defer { stream.close() }

        var data = Data()
        let bufferSize = 4096
        let buffer = UnsafeMutablePointer<UInt8>.allocate(
            capacity: bufferSize
        )
        defer { buffer.deallocate() }

        while stream.hasBytesAvailable {
            let count = stream.read(buffer, maxLength: bufferSize)

            if count < 0 {
                throw stream.streamError ?? ProviderError.invalidRequest(
                    "Unable to read request body."
                )
            }

            if count == 0 {
                break
            }

            data.append(buffer, count: count)
        }

        return data
    }
}
