//
//  ChatCompletionsProvider.swift
//  AgentKit
//
//  Created by Ajay S on 27/11/26.
//

import Foundation

public struct ChatCompletionsProvider: LLMProvider, Sendable {

    private let configuration: ProviderConfiguration
    private let transport: HTTPTransport
    private let codec: ChatCompletionsCodec

    public init(
        configuration: ProviderConfiguration,
        transport: HTTPTransport = HTTPTransport(),
        codec: ChatCompletionsCodec = ChatCompletionsCodec()
    ) {
        self.configuration = configuration
        self.transport = transport
        self.codec = codec
    }

    // MARK: - Generate

    public func generate(
        request: ProviderRequest
    ) async throws -> ProviderResponse {

        let endpoint = configuration.baseURL
            .appendingPathComponent("chat/completions")

        var urlRequest = URLRequest(url: endpoint)

        urlRequest.httpMethod = "POST"
        urlRequest.timeoutInterval = configuration.requestTimeout.timeInterval
        urlRequest.setValue(
            "application/json",
            forHTTPHeaderField: "Content-Type"
        )

        applyAuthentication(to: &urlRequest)

        urlRequest.httpBody = try codec.encodeRequest(request)

        let response: HTTPResponse

        do {
            response = try await transport.send(urlRequest)
        } catch let error as URLError where error.code == .timedOut {
            throw ProviderError.timeout
        }

        guard (200...299).contains(response.statusCode) else {
            throw decodeAPIError(response)
        }

        return try codec.decodeResponse(response.body)
    }

    // MARK: - API Error Decoding

    private func decodeAPIError(
        _ response: HTTPResponse
    ) -> ProviderError {
        do {
            let errorResponse = try JSONDecoder().decode(
                APIErrorResponse.self,
                from: response.body
            )

            return .apiError(
                statusCode: response.statusCode,
                message: errorResponse.error.message,
                type: errorResponse.error.type,
                code: errorResponse.error.code
            )
        } catch {
            return .apiError(
                statusCode: response.statusCode,
                message: "The provider returned an HTTP error without a valid error body.",
                type: nil,
                code: nil
            )
        }
    }

    // MARK: - Streaming

    public func stream(
        request: ProviderRequest
    ) -> AsyncThrowingStream<ProviderStreamEvent, Error> {
        AsyncThrowingStream { continuation in
            continuation.finish(
                throwing: ProviderError.invalidRequest(
                    "Streaming is not implemented yet."
                )
            )
        }
    }

    // MARK: - Authentication

    private func applyAuthentication(
        to request: inout URLRequest
    ) {
        switch configuration.authentication {
        case .none:
            break

        case .bearerToken(let token):
            request.setValue(
                "Bearer \(token)",
                forHTTPHeaderField: "Authorization"
            )

        case .apiKey(let key, let headerName):
            request.setValue(
                key,
                forHTTPHeaderField: headerName
            )

        case .customHeaders(let headers):
            for (name, value) in headers {
                request.setValue(
                    value,
                    forHTTPHeaderField: name
                )
            }
        }
    }
}

// MARK: - API Error Models

private struct APIErrorResponse: Decodable {
    let error: APIErrorDetails
}

private struct APIErrorDetails: Decodable {
    let message: String
    let type: String?
    let code: String?
}

// MARK: - Duration Conversion

private extension Duration {
    var timeInterval: TimeInterval {
        let components = self.components

        return Double(components.seconds)
            + Double(components.attoseconds) / 1_000_000_000_000_000_000
    }
}
