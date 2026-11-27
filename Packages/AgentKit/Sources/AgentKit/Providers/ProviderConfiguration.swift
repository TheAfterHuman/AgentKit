//
//  ProviderConfiguration.swift
//  AgentKit
//
//  Created by Ajay S on 27/11/26.
//

import Foundation

public enum ProviderAuthentication: Sendable {
    case none
    case bearerToken(String)
    case apiKey(String, headerName: String)
    case customHeaders([String: String])
}

public struct ProviderConfiguration: Sendable, CustomDebugStringConvertible {
    public let baseURL: URL
    public let authentication: ProviderAuthentication
    public let requestTimeout: Duration

    public init(
        baseURL: URL,
        authentication: ProviderAuthentication = .none,
        requestTimeout: Duration = .seconds(30)
    ) throws {
        guard let scheme = baseURL.scheme?.lowercased(),
              scheme == "https" || scheme == "http",
              baseURL.host != nil else {
            throw AgentError.invalidConfiguration(
                "baseURL must be a valid HTTP or HTTPS URL."
            )
        }

        guard requestTimeout > .zero else {
            throw AgentError.invalidConfiguration(
                "requestTimeout must be greater than zero."
            )
        }

        try Self.validate(authentication)

        self.baseURL = baseURL
        self.authentication = authentication
        self.requestTimeout = requestTimeout
    }

    // MARK: - Authentication Validation

    private static func validate(
        _ authentication: ProviderAuthentication
    ) throws {
        switch authentication {

        case .none:
            break

        case .bearerToken(let token):
            try validateCredential(token, name: "Bearer token")

        case .apiKey(let key, let headerName):
            try validateCredential(key, name: "API key")
            try validateHeaderName(headerName)

            guard headerName.caseInsensitiveCompare("Content-Type") != .orderedSame else {
                throw invalidConfiguration(
                    "API key header cannot be Content-Type."
                )
            }

        case .customHeaders(let headers):
            var normalizedNames = Set<String>()

            for (name, value) in headers {
                try validateHeaderName(name)
                try validateHeaderValue(value)

                let normalizedName = name.lowercased()

                guard normalizedNames.insert(normalizedName).inserted else {
                    throw invalidConfiguration(
                        "Duplicate HTTP header: \(name)."
                    )
                }

                guard normalizedName != "authorization" else {
                    throw invalidConfiguration(
                        "Authorization must be configured using bearerToken or apiKey."
                    )
                }

                guard normalizedName != "content-type" else {
                    throw invalidConfiguration(
                        "Content-Type is managed internally by AgentKit."
                    )
                }
            }
        }
    }

    // MARK: - Helpers

    private static func validateCredential(
        _ value: String,
        name: String
    ) throws {
        guard !value.trimmingCharacters(
            in: .whitespacesAndNewlines
        ).isEmpty else {
            throw invalidConfiguration("\(name) cannot be empty.")
        }

        guard !value.contains("\r"), !value.contains("\n") else {
            throw invalidConfiguration(
                "\(name) contains invalid characters."
            )
        }
    }

    private static func validateHeaderName(
        _ name: String
    ) throws {
        let allowedPunctuation = "!#$%&'*+-.^_`|~"

        guard !name.isEmpty,
              name.unicodeScalars.allSatisfy({
                  let value = $0.value

                  return (65...90).contains(value)
                      || (97...122).contains(value)
                      || (48...57).contains(value)
                      || allowedPunctuation.unicodeScalars.contains($0)
              }) else {
            throw invalidConfiguration(
                "Invalid HTTP header name: \(name)."
            )
        }
    }

    private static func validateHeaderValue(
        _ value: String
    ) throws {
        guard !value.trimmingCharacters(
            in: .whitespacesAndNewlines
        ).isEmpty else {
            throw invalidConfiguration(
                "HTTP header values cannot be empty."
            )
        }

        guard value.unicodeScalars.allSatisfy({
            let character = $0.value
            return character == 9 || (32...126).contains(character)
                || (128...255).contains(character)
        }) else {
            throw invalidConfiguration(
                "HTTP header contains invalid characters."
            )
        }
    }

    private static func invalidConfiguration(
        _ message: String
    ) -> AgentError {
        .invalidConfiguration(message)
    }

    public var debugDescription: String {
        """
        ProviderConfiguration(
            baseURL: \(baseURL),
            authentication: <redacted>,
            requestTimeout: \(requestTimeout)
        )
        """
    }
}
