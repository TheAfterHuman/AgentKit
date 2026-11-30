//
//  HTTPTransport.swift
//  AgentKit
//
//  Created by Ajay S on 27/11/26.
//

import Foundation

public struct HTTPResponse: Sendable, Equatable {
    public let statusCode: Int
    public let headers: [String: String]
    public let body: Data

    public init(
        statusCode: Int,
        headers: [String: String],
        body: Data
    ) {
        self.statusCode = statusCode
        self.headers = headers
        self.body = body
    }
}

public struct HTTPStreamResponse: Sendable {
    public let statusCode: Int
    public let headers: [String: String]
    public let body: AsyncThrowingStream<Data, Error>
}

public struct HTTPTransport: Sendable {

    private let session: URLSession

    public init(session: URLSession = .shared) {
        self.session = session
    }

    // MARK: - Non-streaming

    public func send(
        _ request: URLRequest
    ) async throws -> HTTPResponse {

        let data: Data
        let response: URLResponse

        do {
            (data, response) = try await session.data(for: request)

        } catch is CancellationError {
            throw CancellationError()

        } catch let error as URLError where error.code == .cancelled {
            throw CancellationError()

        } catch let error as URLError where error.code == .timedOut {
            throw ProviderError.timeout
        }

        guard let httpResponse = response as? HTTPURLResponse else {
            throw ProviderError.invalidResponse(
                "Expected an HTTP response."
            )
        }

        return HTTPResponse(
            statusCode: httpResponse.statusCode,
            headers: Self.headers(from: httpResponse),
            body: data
        )
    }

    // MARK: - Streaming

    public func stream(
        _ request: URLRequest
    ) async throws -> HTTPStreamResponse {

        let bytes: URLSession.AsyncBytes
        let response: URLResponse

        do {
            (bytes, response) = try await session.bytes(for: request)

        } catch is CancellationError {
            throw CancellationError()

        } catch let error as URLError where error.code == .cancelled {
            throw CancellationError()

        } catch let error as URLError where error.code == .timedOut {
            throw ProviderError.timeout
        }

        guard let httpResponse = response as? HTTPURLResponse else {
            throw ProviderError.invalidResponse(
                "Expected an HTTP response."
            )
        }

        let body = AsyncThrowingStream<Data, Error> {
            continuation in

            let task = Task {
                do {
                    var buffer = Data()

                    for try await byte in bytes {
                        try Task.checkCancellation()

                        buffer.append(byte)

                        if byte == 0x0A || byte == 0x0D || buffer.count >= 4096 {
                            continuation.yield(buffer)
                            buffer.removeAll(keepingCapacity: true)
                        }
                    }

                    if !buffer.isEmpty {
                        continuation.yield(buffer)
                    }

                    continuation.finish()

                } catch is CancellationError {
                    continuation.finish(
                        throwing: CancellationError()
                    )

                } catch let error as URLError
                    where error.code == .cancelled {
                    continuation.finish(
                        throwing: CancellationError()
                    )

                } catch let error as URLError
                    where error.code == .timedOut {
                    continuation.finish(
                        throwing: ProviderError.timeout
                    )

                } catch {
                    continuation.finish(throwing: error)
                }
            }

            continuation.onTermination = { @Sendable _ in
                task.cancel()
            }
        }

        return HTTPStreamResponse(
            statusCode: httpResponse.statusCode,
            headers: Self.headers(from: httpResponse),
            body: body
        )
    }

    // MARK: - Helpers

    private static func headers(
        from response: HTTPURLResponse
    ) -> [String: String] {

        var headers: [String: String] = [:]

        for (key, value) in response.allHeaderFields {
            headers[String(describing: key)] = String(describing: value)
        }

        return headers
    }
}

