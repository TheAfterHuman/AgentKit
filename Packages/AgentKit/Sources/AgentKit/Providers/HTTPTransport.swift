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

public struct HTTPTransport: Sendable {

    private let session: URLSession

    public init(session: URLSession = .shared) {
        self.session = session
    }

    public func send(
        _ request: URLRequest
    ) async throws -> HTTPResponse {

        let data: Data
        let response: URLResponse

        try Task.checkCancellation()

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

        var headers: [String: String] = [:]

        for (key, value) in httpResponse.allHeaderFields {
            headers[String(describing: key)] = String(describing: value)
        }

        return HTTPResponse(
            statusCode: httpResponse.statusCode,
            headers: headers,
            body: data
        )
    }
}
