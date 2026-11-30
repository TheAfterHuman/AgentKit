//
//  ChatCompletionsCodecStreamingTests.swift
//  AgentKit
//
//  Created by Ajay S on 27/11/26.
//

import XCTest
@testable import AgentKit

final class ChatCompletionsCodecStreamingTests: XCTestCase {

    private let codec = ChatCompletionsCodec()

    // MARK: - Request Encoding

    func testEncodeStreamingRequest() throws {
        let request = ProviderRequest(
            model: "test-model",
            messages: [
                ProviderMessage(role: .user, content: "Hello")
            ]
        )

        let data = try codec.encodeStreamingRequest(request)
        let json = try XCTUnwrap(
            JSONSerialization.jsonObject(with: data) as? [String: Any]
        )

        XCTAssertEqual(json["model"] as? String, "test-model")
        XCTAssertEqual(json["stream"] as? Bool, true)
    }

    // MARK: - Text Deltas

    func testDecodeTextDelta() throws {
        let events = try decode("""
        {
            "choices": [{
                "index": 0,
                "delta": {"content": "Hello"},
                "finish_reason": null
            }]
        }
        """)

        XCTAssertEqual(
            events,
            [.textDelta(choiceIndex: 0, text: "Hello")]
        )
    }

    // MARK: - Multiple Choices

    func testDecodeMultipleChoices() throws {
        let events = try decode("""
        {
            "choices": [
                {
                    "index": 0,
                    "delta": {"content": "Hello"},
                    "finish_reason": null
                },
                {
                    "index": 1,
                    "delta": {"content": "Hi"},
                    "finish_reason": null
                }
            ]
        }
        """)

        XCTAssertEqual(
            events,
            [
                .textDelta(choiceIndex: 0, text: "Hello"),
                .textDelta(choiceIndex: 1, text: "Hi")
            ]
        )
    }

    // MARK: - Tool Calls

    func testDecodeToolCallDelta() throws {
        let events = try decode("""
        {
            "choices": [{
                "index": 0,
                "delta": {
                    "tool_calls": [{
                        "index": 0,
                        "id": "call_123",
                        "function": {
                            "name": "add_numbers",
                            "arguments": "{\\"a\\":17"
                        }
                    }]
                },
                "finish_reason": null
            }]
        }
        """)

        XCTAssertEqual(
            events,
            [
                .toolCallDelta(
                    choiceIndex: 0,
                    delta: ProviderToolCallDelta(
                        index: 0,
                        id: "call_123",
                        name: "add_numbers",
                        arguments: "{\"a\":17"
                    )
                )
            ]
        )
    }

    func testDecodeMultipleToolCallDeltas() throws {
        let events = try decode("""
        {
            "choices": [{
                "index": 0,
                "delta": {
                    "tool_calls": [
                        {
                            "index": 0,
                            "id": "call_1",
                            "function": {
                                "name": "add",
                                "arguments": "{\\"a\\":1}"
                            }
                        },
                        {
                            "index": 1,
                            "id": "call_2",
                            "function": {
                                "name": "subtract",
                                "arguments": "{\\"a\\":2}"
                            }
                        }
                    ]
                },
                "finish_reason": null
            }]
        }
        """)

        XCTAssertEqual(events.count, 2)

        XCTAssertEqual(
            events[0],
            .toolCallDelta(
                choiceIndex: 0,
                delta: ProviderToolCallDelta(
                    index: 0,
                    id: "call_1",
                    name: "add",
                    arguments: "{\"a\":1}"
                )
            )
        )

        XCTAssertEqual(
            events[1],
            .toolCallDelta(
                choiceIndex: 0,
                delta: ProviderToolCallDelta(
                    index: 1,
                    id: "call_2",
                    name: "subtract",
                    arguments: "{\"a\":2}"
                )
            )
        )
    }

    // MARK: - Completion

    func testDecodeFinishReason() throws {
        let events = try decode("""
        {
            "choices": [{
                "index": 0,
                "delta": {},
                "finish_reason": "tool_calls"
            }]
        }
        """)

        XCTAssertEqual(
            events,
            [.completed(choiceIndex: 0, reason: .toolCalls)]
        )
    }

    // MARK: - Special Cases

    func testDecodeDoneMarker() throws {
        let events = try codec.decodeStreamingEvent(
            ServerSentEvent(data: "[DONE]")
        )

        XCTAssertTrue(events.isEmpty)
    }

    func testDecodeInvalidJSON() {
        XCTAssertThrowsError(
            try decode("invalid json")
        )
    }

    // MARK: - Helpers

    private func decode(
        _ json: String
    ) throws -> [ProviderStreamEvent] {
        try codec.decodeStreamingEvent(
            ServerSentEvent(data: json)
        )
    }
}
