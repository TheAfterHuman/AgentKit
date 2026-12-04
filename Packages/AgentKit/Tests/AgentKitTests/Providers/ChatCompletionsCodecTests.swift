//
//  ChatCompletionsCodecTests.swift
//  AgentKit
//
//  Created by Ajay S on 27/11/26.
//

import XCTest
@testable import AgentKit

final class ChatCompletionsCodecTests: XCTestCase {

    private let codec = ChatCompletionsCodec()

    // MARK: - Request Encoding

    func testEncodeRequest() throws {
        let request = ProviderRequest(
            model: "qwen/qwen3.8-27b",
            messages: [
                ProviderMessage(role: .user, content: "Hello")
            ]
        )

        let data = try codec.encodeRequest(request)
        let json = try XCTUnwrap(
            JSONSerialization.jsonObject(with: data) as? [String: Any]
        )

        XCTAssertEqual(json["model"] as? String, "qwen/qwen3.8-27b")

        let messages = try XCTUnwrap(
            json["messages"] as? [[String: Any]]
        )

        XCTAssertEqual(messages.count, 1)
        XCTAssertEqual(messages[0]["role"] as? String, "user")
        XCTAssertEqual(messages[0]["content"] as? String, "Hello")
    }

    func testEncodeRequestWithTools() throws {
        let request = ProviderRequest(
            model: "qwen/qwen3.8-27b",
            messages: [
                ProviderMessage(role: .user, content: "Add 2 and 3")
            ],
            tools: [
                ProviderToolDefinition(
                    name: "add_numbers",
                    description: "Adds two numbers",
                    parameters: [
                        "type": .string("object"),
                        "properties": .object([
                            "a": .object(["type": .string("number")]),
                            "b": .object(["type": .string("number")])
                        ]),
                        "required": .array([
                            .string("a"),
                            .string("b")
                        ])
                    ]
                )
            ]
        )

        let data = try codec.encodeRequest(request)
        let json = try XCTUnwrap(
            JSONSerialization.jsonObject(with: data) as? [String: Any]
        )

        let tools = try XCTUnwrap(json["tools"] as? [[String: Any]])
        let function = try XCTUnwrap(
            tools.first?["function"] as? [String: Any]
        )

        XCTAssertEqual(function["name"] as? String, "add_numbers")
        XCTAssertEqual(function["description"] as? String, "Adds two numbers")
    }

    // MARK: - Response Decoding

    func testDecodeTextResponse() throws {
        let json = """
        {
            "choices": [
                {
                    "message": {
                        "role": "assistant",
                        "content": "Hello there"
                    },
                    "finish_reason": "stop"
                }
            ]
        }
        """

        let response = try codec.decodeResponse(Data(json.utf8))

        XCTAssertEqual(response.text, "Hello there")
        XCTAssertTrue(response.toolCalls.isEmpty)
        XCTAssertEqual(response.finishReason, .stop)
    }

    func testDecodeToolCallResponse() throws {
        let json = """
        {
            "choices": [
                {
                    "message": {
                        "role": "assistant",
                        "content": null,
                        "tool_calls": [
                            {
                                "id": "call_123",
                                "type": "function",
                                "function": {
                                    "name": "add_numbers",
                                    "arguments": "{\\"a\\":2,\\"b\\":3}"
                                }
                            }
                        ]
                    },
                    "finish_reason": "tool_calls"
                }
            ]
        }
        """

        let response = try codec.decodeResponse(Data(json.utf8))

        XCTAssertEqual(response.finishReason, .toolCalls)
        XCTAssertEqual(response.toolCalls.count, 1)
        XCTAssertEqual(response.toolCalls[0].id, "call_123")
        XCTAssertEqual(response.toolCalls[0].name, "add_numbers")
        XCTAssertEqual(
            response.toolCalls[0].arguments,
            #"{"a":2,"b":3}"#
        )
    }

    func testDecodeInvalidJSON() {
        let invalidJSON = Data("not valid JSON".utf8)

        XCTAssertThrowsError(
            try codec.decodeResponse(invalidJSON)
        ) { error in
            guard case ProviderError.invalidResponse = error else {
                return XCTFail("Expected ProviderError.invalidResponse")
            }
        }
    }

    func testDecodeResponseWithNoChoices() {
        let json = """
        {
            "choices": []
        }
        """

        XCTAssertThrowsError(
            try codec.decodeResponse(Data(json.utf8))
        ) { error in
            guard case ProviderError.invalidResponse = error else {
                return XCTFail("Expected ProviderError.invalidResponse")
            }
        }
    }

    // MARK: - Streaming Response Decoding

    func testDecodeStreamingAPIError() {
        let json = """
        {
            "error": {
                "message": "Rate limit exceeded",
                "type": "rate_limit_error",
                "code": "rate_limit_exceeded"
            }
        }
        """

        let event = ServerSentEvent(data: json)

        XCTAssertThrowsError(
            try codec.decodeStreamingEvent(event)
        ) { error in
            guard case ProviderError.apiError(
                let statusCode,
                let message,
                let type,
                let code
            ) = error else {
                return XCTFail("Expected ProviderError.apiError")
            }

            XCTAssertEqual(statusCode, 200)
            XCTAssertEqual(message, "Rate limit exceeded")
            XCTAssertEqual(type, "rate_limit_error")
            XCTAssertEqual(code, "rate_limit_exceeded")
        }
    }

    func testDecodeMalformedStreamingPayload() {
        let event = ServerSentEvent(data: "not valid JSON")

        XCTAssertThrowsError(
            try codec.decodeStreamingEvent(event)
        ) { error in
            guard case ProviderError.invalidResponse = error else {
                return XCTFail("Expected ProviderError.invalidResponse")
            }
        }
    }
}

