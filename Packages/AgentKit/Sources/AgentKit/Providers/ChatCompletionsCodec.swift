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
            temperature: request.temperature
        )

        return try JSONEncoder().encode(body)
    }

    // MARK: - Response Decoding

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

    enum CodingKeys: String, CodingKey {
        case model
        case messages
        case tools
        case maxCompletionTokens = "max_completion_tokens"
        case temperature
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

// MARK: - API Response Models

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
