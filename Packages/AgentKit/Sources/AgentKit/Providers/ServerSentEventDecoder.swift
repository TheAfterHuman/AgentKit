//
//  ServerSentEventDecoder.swift
//  AgentKit
//
//  Created by Ajay S on 27/11/26.
//

import Foundation

public struct ServerSentEvent: Sendable, Equatable {

    public let data: String
    public let event: String?
    public let id: String?

    public init(
        data: String,
        event: String? = nil,
        id: String? = nil
    ) {
        self.data = data
        self.event = event
        self.id = id
    }
}

public struct ServerSentEventDecoder: Sendable {

    private var buffer: [UInt8] = []
    private var dataLines: [String] = []
    private var eventType: String?
    private var lastEventID: String?

    public init() {}

    // MARK: - Incremental Decoding

    public mutating func append(
        _ data: Data
    ) -> [ServerSentEvent] {

        buffer.append(contentsOf: data)

        return process(consumeLines(final: false))
    }

    // MARK: - End of Stream

    public mutating func finish() -> [ServerSentEvent] {

        let events = process(consumeLines(final: true))

        // Discard any event that was not terminated by a blank line.
        dataLines.removeAll()
        eventType = nil

        return events
    }

    // MARK: - Line Processing

    private mutating func consumeLines(
        final: Bool
    ) -> [[UInt8]] {

        var lines: [[UInt8]] = []
        var index = 0
        var consumed = 0

        while index < buffer.count {

            let byte = buffer[index]

            if byte == 0x0A {
                lines.append(Array(buffer[consumed..<index]))
                index += 1
                consumed = index

            } else if byte == 0x0D {

                // Wait for a possible LF in the next chunk.
                if index + 1 == buffer.count && !final {
                    break
                }

                lines.append(Array(buffer[consumed..<index]))

                if index + 1 < buffer.count &&
                    buffer[index + 1] == 0x0A {
                    index += 2
                } else {
                    index += 1
                }

                consumed = index

            } else {
                index += 1
            }
        }

        if consumed > 0 {
            buffer.removeFirst(consumed)
        }

        // At EOF, process a final unterminated line.
        // It will not dispatch an event unless a blank line
        // was already encountered.
        if final && !buffer.isEmpty {
            lines.append(buffer)
            buffer.removeAll()
        }

        return lines
    }

    // MARK: - SSE Parsing

    private mutating func process(
        _ lines: [[UInt8]]
    ) -> [ServerSentEvent] {

        var events: [ServerSentEvent] = []

        for bytes in lines {

            let line = String(decoding: bytes, as: UTF8.self)

            if line.isEmpty {
                if let event = dispatchEvent() {
                    events.append(event)
                }

                continue
            }

            // Ignore comments.
            guard !line.hasPrefix(":") else {
                continue
            }

            let field: String
            var value: String

            if let separator = line.firstIndex(of: ":") {

                field = String(line[..<separator])
                value = String(line[line.index(after: separator)...])

                if value.hasPrefix(" ") {
                    value.removeFirst()
                }

            } else {
                field = line
                value = ""
            }

            switch field {

            case "data":
                dataLines.append(value)

            case "event":
                eventType = value

            case "id":
                if !value.contains("\0") {
                    lastEventID = value
                }

            default:
                break
            }
        }

        return events
    }

    // MARK: - Event Dispatch

    private mutating func dispatchEvent() -> ServerSentEvent? {

        defer {
            dataLines.removeAll()
            eventType = nil
        }

        guard !dataLines.isEmpty else {
            return nil
        }

        return ServerSentEvent(
            data: dataLines.joined(separator: "\n"),
            event: eventType,
            id: lastEventID
        )
    }
}

