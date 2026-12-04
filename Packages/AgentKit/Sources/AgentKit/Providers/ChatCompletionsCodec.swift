//
//  ChatCompletionsCodec.swift
//  AgentKit
//
//  Created by Ajay S on 27/11/26.
//

import Foundation

public struct ChatCompletionsCodec: Sendable {

    public init() {}

    // MARK: - Request Encoding

    public func encodeRequest(
        _ request: ProviderRequest
    ) throws -> Data {
        try encodeRequest(request, stream: nil)
    }

    public func encodeStreamingRequest(
        _ request: ProviderRequest
    ) throws -> Data {
        try encodeRequest(request, stream: true)
    }

    private func encodeRequest(
        _ request: ProviderRequest,
        stream: Bool?
    ) throws -> Data {

        let messages = request.messages.map { message in
            ChatMessage(
                role: message.role.rawValue,
                content: message.content.isEmpty ? nil : message.content,
                toolCallID: message.toolCallID,
                toolName: message.toolName,
                toolCalls: message.toolCalls.isEmpty ? nil :
                    message.toolCalls.map {
                        ChatToolCall(
                            id: $0.id,
                            type: "function",
                            function: ChatFunctionCall(
                                name: $0.name,
                                arguments: $0.arguments
                            )
                        )
                    }
            )
        }

        let tools = request.tools.map { tool in
            ChatToolDefinition(
                type: "function",
                function: ChatFunctionDefinition(
                    name: tool.name,
                    description: tool.description,
                    parameters: tool.parameters
                )
            )
        }

        let body = ChatRequestBody(
            model: request.model,
            messages: messages,
            tools: tools.isEmpty ? nil : tools,
            maxCompletionTokens: request.maxOutputTokens,
            temperature: request.temperature,
            stream: stream
        )

        return try JSONEncoder().encode(body)
    }

    // MARK: - Non-streaming Response Decoding

    public func decodeResponse(
        _ data: Data
    ) throws -> ProviderResponse {

        let response: ChatResponse

        do {
            response = try JSONDecoder().decode(
                ChatResponse.self,
                from: data
            )
        } catch {
            throw ProviderError.invalidResponse(
                "Unable to decode Chat Completions response: \(error)"
            )
        }

        guard let choice = response.choices.first else {
            throw ProviderError.invalidResponse(
                "Response contains no choices."
            )
        }

        let toolCalls = (choice.message.toolCalls ?? []).map {
            ProviderToolCall(
                id: $0.id,
                name: $0.function.name,
                arguments: $0.function.arguments
            )
        }

        return ProviderResponse(
            text: choice.message.content,
            toolCalls: toolCalls,
            finishReason: mapFinishReason(choice.finishReason)
        )
    }

    // MARK: - Streaming Response Decoding

    public func decodeStreamingEvent(
        _ event: ServerSentEvent
    ) throws -> [ProviderStreamEvent] {

        // [DONE] is the protocol's stream-termination marker.
        guard event.data != "[DONE]" else {
            return []
        }

        let data = Data(event.data.utf8)
        let decoder = JSONDecoder()

        // Detect provider-level errors, including errors
        // returned with HTTP 200.
        if let errorResponse = try? decoder.decode(
            ChatStreamingError.self,
            from: data
        ) {
            throw ProviderError.apiError(
                statusCode: 200,
                message: errorResponse.error.message,
                type: errorResponse.error.type,
                code: errorResponse.error.code
            )
        }

        let chunk: ChatStreamingChunk

        do {
            chunk = try decoder.decode(
                ChatStreamingChunk.self,
                from: data
            )
        } catch {
            throw ProviderError.invalidResponse(
                "Unable to decode streaming event: \(error)"
            )
        }

        var events: [ProviderStreamEvent] = []

        // Process every response choice in this payload.
        for choice in chunk.choices {
            guard let delta = choice.delta else {
                if let finishReason = choice.finishReason {
                    events.append(
                        .completed(
                            choiceIndex: choice.index,
                            reason: mapFinishReason(finishReason)
                        )
                    )
                }
                continue
            }

            if let content = delta.content, !content.isEmpty {
                events.append(
                    .textDelta(
                        choiceIndex: choice.index,
                        text: content
                    )
                )
            }

            // One choice can contain multiple tool-call deltas.
            for toolCall in delta.toolCalls ?? [] {
                guard toolCall.index >= 0 else {
                    throw ProviderError.invalidResponse(
                        "Invalid tool-call index."
                    )
                }

                let toolDelta = ProviderToolCallDelta(
                    index: toolCall.index,
                    id: toolCall.id,
                    name: toolCall.function?.name,
                    arguments: toolCall.function?.arguments
                )

                events.append(
                    .toolCallDelta(
                        choiceIndex: choice.index,
                        delta: toolDelta
                    )
                )
            }

            if let finishReason = choice.finishReason {
                events.append(
                    .completed(
                        choiceIndex: choice.index,
                        reason: mapFinishReason(finishReason)
                    )
                )
            }
        }

        return events
    }

    // MARK: - Finish Reason Mapping

    private func mapFinishReason(
        _ reason: String?
    ) -> ProviderResponse.FinishReason {
        switch reason {
        case "stop":
            return .stop
        case "tool_calls":
            return .toolCalls
        case "length":
            return .length
        default:
            return .unknown
        }
    }
}

// MARK: - API Request Models

private struct ChatRequestBody: Encodable {
    let model: String
    let messages: [ChatMessage]
    let tools: [ChatToolDefinition]?
    let maxCompletionTokens: Int?
    let temperature: Double?
    let stream: Bool?

    enum CodingKeys: String, CodingKey {
        case model
        case messages
        case tools
        case maxCompletionTokens = "max_completion_tokens"
        case temperature
        case stream
    }
}

private struct ChatMessage: Encodable {
    let role: String
    let content: String?
    let toolCallID: String?
    let toolName: String?
    let toolCalls: [ChatToolCall]?

    enum CodingKeys: String, CodingKey {
        case role
        case content
        case toolCallID = "tool_call_id"
        case toolName = "name"
        case toolCalls = "tool_calls"
    }
}

private struct ChatToolDefinition: Encodable {
    let type: String
    let function: ChatFunctionDefinition
}

private struct ChatFunctionDefinition: Encodable {
    let name: String
    let description: String
    let parameters: [String: JSONValue]
}

private struct ChatToolCall: Codable {
    let id: String
    let type: String
    let function: ChatFunctionCall
}

private struct ChatFunctionCall: Codable {
    let name: String
    let arguments: String
}

// MARK: - Non-streaming API Response Models

private struct ChatResponse: Decodable {
    let choices: [ChatChoice]
}

private struct ChatChoice: Decodable {
    let message: ChatResponseMessage
    let finishReason: String?

    enum CodingKeys: String, CodingKey {
        case message
        case finishReason = "finish_reason"
    }
}

private struct ChatResponseMessage: Decodable {
    let content: String?
    let toolCalls: [ChatToolCall]?

    enum CodingKeys: String, CodingKey {
        case content
        case toolCalls = "tool_calls"
    }
}

// MARK: - Streaming API Response Models

private struct ChatStreamingChunk: Decodable {
    let choices: [ChatStreamingChoice]
}

private struct ChatStreamingChoice: Decodable {
    let index: Int
    let delta: ChatStreamingDelta?
    let finishReason: String?

    enum CodingKeys: String, CodingKey {
        case index
        case delta
        case finishReason = "finish_reason"
    }
}

private struct ChatStreamingDelta: Decodable {
    let content: String?
    let toolCalls: [ChatStreamingToolCall]?

    enum CodingKeys: String, CodingKey {
        case content
        case toolCalls = "tool_calls"
    }
}

private struct ChatStreamingToolCall: Decodable {
    let index: Int
    let id: String?
    let function: ChatStreamingFunction?
}

private struct ChatStreamingFunction: Decodable {
    let name: String?
    let arguments: String?
}

// MARK: - Streaming Error Model

private struct ChatStreamingError: Decodable {
    let error: APIErrorDetails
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

