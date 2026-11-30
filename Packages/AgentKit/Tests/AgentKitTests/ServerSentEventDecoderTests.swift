//
//  ServerSentEventDecoderTests.swift
//  AgentKit
//
//  Created by Ajay S on 27/11/26.
//

import XCTest
@testable import AgentKit

final class ServerSentEventDecoderTests: XCTestCase {

    func testDecodeSingleEvent() {
        var decoder = ServerSentEventDecoder()

        let events = decoder.append(
            Data("data: Hello\n\n".utf8)
        )

        XCTAssertEqual(
            events,
            [ServerSentEvent(data: "Hello")]
        )
    }

    func testDecodeMultipleEventsInOneChunk() {
        var decoder = ServerSentEventDecoder()

        let events = decoder.append(
            Data("data: First\n\ndata: Second\n\n".utf8)
        )

        XCTAssertEqual(
            events,
            [
                ServerSentEvent(data: "First"),
                ServerSentEvent(data: "Second")
            ]
        )
    }

    func testDecodeEventSplitAcrossChunks() {
        var decoder = ServerSentEventDecoder()

        let first = decoder.append(
            Data("data: Hel".utf8)
        )

        let second = decoder.append(
            Data("lo\n\n".utf8)
        )

        XCTAssertTrue(first.isEmpty)

        XCTAssertEqual(
            second,
            [ServerSentEvent(data: "Hello")]
        )
    }

    func testDecodeMultipleDataLines() {
        var decoder = ServerSentEventDecoder()

        let events = decoder.append(
            Data("data: Hello\ndata: World\n\n".utf8)
        )

        XCTAssertEqual(
            events,
            [ServerSentEvent(data: "Hello\nWorld")]
        )
    }

    func testDecodeCRLFLineEndings() {
        var decoder = ServerSentEventDecoder()

        let events = decoder.append(
            Data("data: Hello\r\n\r\n".utf8)
        )

        XCTAssertEqual(
            events,
            [ServerSentEvent(data: "Hello")]
        )
    }

    func testDecodeCRLineEndings() {
        var decoder = ServerSentEventDecoder()

        let firstEvents = decoder.append(
            Data("data: Hello\r\r".utf8)
        )

        let finalEvents = decoder.finish()

        XCTAssertTrue(firstEvents.isEmpty)

        XCTAssertEqual(
            finalEvents,
            [ServerSentEvent(data: "Hello")]
        )
    }

    func testIgnoreComments() {
        var decoder = ServerSentEventDecoder()

        let events = decoder.append(
            Data(": heartbeat\ndata: Hello\n\n".utf8)
        )

        XCTAssertEqual(
            events,
            [ServerSentEvent(data: "Hello")]
        )
    }

    func testDecodeEventAndID() {
        var decoder = ServerSentEventDecoder()

        let events = decoder.append(
            Data("id: 123\nevent: message\ndata: Hello\n\n".utf8)
        )

        XCTAssertEqual(
            events,
            [
                ServerSentEvent(
                    data: "Hello",
                    event: "message",
                    id: "123"
                )
            ]
        )
    }

    func testIncompleteEventIsDiscardedOnFinish() {
        var decoder = ServerSentEventDecoder()

        let events = decoder.append(
            Data("data: Incomplete".utf8)
        )

        XCTAssertTrue(events.isEmpty)

        let finalEvents = decoder.finish()

        XCTAssertTrue(finalEvents.isEmpty)
    }

    func testEmptyDataEventIsNotEmitted() {
        var decoder = ServerSentEventDecoder()

        let events = decoder.append(
            Data("\n\n".utf8)
        )

        XCTAssertTrue(events.isEmpty)
    }
}
