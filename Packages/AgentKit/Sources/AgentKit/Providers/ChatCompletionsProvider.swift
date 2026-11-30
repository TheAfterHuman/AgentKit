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

    // MARK: - Non-streaming Generation

    public func generate(
        request: ProviderRequest
    ) async throws -> ProviderResponse {

        let urlRequest = try makeURLRequest(
            request: request,
            streaming: false
        )

        let response = try await transport.send(urlRequest)

        guard (200...299).contains(response.statusCode) else {
            throw decodeAPIError(response)
        }

        return try codec.decodeResponse(response.body)
    }

    // MARK: - Streaming Generation

    public func stream(
        request: ProviderRequest
    ) -> AsyncThrowingStream<ProviderStreamEvent, Error> {

        AsyncThrowingStream { continuation in

            let task = Task {
                do {
                    let urlRequest = try makeURLRequest(
                        request: request,
                        streaming: true
                    )

                    let response = try await transport.stream(urlRequest)

                    // Handle HTTP errors before attempting SSE decoding.
                    guard (200...299).contains(response.statusCode) else {

                        var errorBody = Data()

                        for try await chunk in response.body {
                            try Task.checkCancellation()
                            errorBody.append(chunk)
                        }

                        throw decodeAPIError(
                            HTTPResponse(
                                statusCode: response.statusCode,
                                headers: response.headers,
                                body: errorBody
                            )
                        )
                    }

                    var decoder = ServerSentEventDecoder()

                    var observedChoices = Set<Int>()
                    var completedChoices = Set<Int>()

                    // Emit a fallback completion if the provider ends
                    // without sending a finish_reason for a choice.
                    func completeRemainingChoices() {
                        let remaining = observedChoices
                            .subtracting(completedChoices)
                            .sorted()

                        for choiceIndex in remaining {
                            continuation.yield(
                                .completed(
                                    choiceIndex: choiceIndex,
                                    reason: .unknown
                                )
                            )
                        }
                    }

                    // Process incoming network chunks.
                    for try await chunk in response.body {

                        try Task.checkCancellation()

                        let serverEvents = decoder.append(chunk)

                        for serverEvent in serverEvents {

                            // [DONE] terminates the Chat Completions stream.
                            if serverEvent.data == "[DONE]" {
                                completeRemainingChoices()
                                continuation.finish()
                                return
                            }

                            guard !serverEvent.data.isEmpty else {
                                continue
                            }

                            let providerEvents = try codec
                                .decodeStreamingEvent(serverEvent)

                            for event in providerEvents {

                                switch event {

                                case .textDelta(let choiceIndex, _):
                                    observedChoices.insert(choiceIndex)

                                case .toolCallDelta(let choiceIndex, _):
                                    observedChoices.insert(choiceIndex)

                                case .completed(let choiceIndex, _):
                                    observedChoices.insert(choiceIndex)
                                    completedChoices.insert(choiceIndex)
                                }

                                continuation.yield(event)
                            }
                        }
                    }

                    // Process any complete events remaining at EOF.
                    for serverEvent in decoder.finish() {

                        if serverEvent.data == "[DONE]" {
                            break
                        }

                        guard !serverEvent.data.isEmpty else {
                            continue
                        }

                        let providerEvents = try codec
                            .decodeStreamingEvent(serverEvent)

                        for event in providerEvents {

                            switch event {

                            case .textDelta(let choiceIndex, _):
                                observedChoices.insert(choiceIndex)

                            case .toolCallDelta(let choiceIndex, _):
                                observedChoices.insert(choiceIndex)

                            case .completed(let choiceIndex, _):
                                observedChoices.insert(choiceIndex)
                                completedChoices.insert(choiceIndex)
                            }

                            continuation.yield(event)
                        }
                    }

                    completeRemainingChoices()
                    continuation.finish()

                } catch is CancellationError {
                    continuation.finish(
                        throwing: CancellationError()
                    )

                } catch {
                    continuation.finish(throwing: error)
                }
            }

            // Cancel network work when the consumer stops reading.
            continuation.onTermination = { @Sendable _ in
                task.cancel()
            }
        }
    }

    // MARK: - Request Construction

    private func makeURLRequest(
        request: ProviderRequest,
        streaming: Bool
    ) throws -> URLRequest {

        let endpoint = configuration.baseURL
            .appendingPathComponent("chat/completions")

        var urlRequest = URLRequest(url: endpoint)

        urlRequest.httpMethod = "POST"
        urlRequest.timeoutInterval =
            configuration.requestTimeout.timeInterval

        urlRequest.setValue(
            "application/json",
            forHTTPHeaderField: "Content-Type"
        )

        applyAuthentication(to: &urlRequest)

        if streaming {
            urlRequest.httpBody = try codec.encodeStreamingRequest(request)
        } else {
            urlRequest.httpBody = try codec.encodeRequest(request)
        }

        return urlRequest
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

    // MARK: - API Error Handling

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
            + Double(components.attoseconds)
            / 1_000_000_000_000_000_000
    }
}

