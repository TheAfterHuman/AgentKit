//
//  ProviderConfigurationTests.swift
//  AgentKit
//
//  Created by Ajay S on 27/11/26.
//

import XCTest
@testable import AgentKit

final class ProviderConfigurationTests: XCTestCase {

    private let baseURL = URL(string: "https://example.com/v1")!

    // MARK: - Valid Configuration

    func testValidBearerTokenConfiguration() throws {
        let configuration = try ProviderConfiguration(
            baseURL: baseURL,
            authentication: .bearerToken("test-token")
        )

        XCTAssertEqual(configuration.baseURL, baseURL)
    }

    func testValidCustomHeadersConfiguration() throws {
        let configuration = try ProviderConfiguration(
            baseURL: baseURL,
            authentication: .customHeaders([
                "X-API-Key": "test-key",
                "X-Client-ID": "agentkit"
            ])
        )

        XCTAssertEqual(configuration.baseURL, baseURL)
    }

    // MARK: - Credential Validation

    func testRejectsEmptyBearerToken() {
        XCTAssertThrowsError(
            try ProviderConfiguration(
                baseURL: baseURL,
                authentication: .bearerToken("  ")
            )
        )
    }

    func testRejectsEmptyAPIKey() {
        XCTAssertThrowsError(
            try ProviderConfiguration(
                baseURL: baseURL,
                authentication: .apiKey(
                    "",
                    headerName: "X-API-Key"
                )
            )
        )
    }

    // MARK: - Header Validation

    func testRejectsInvalidHeaderName() {
        XCTAssertThrowsError(
            try ProviderConfiguration(
                baseURL: baseURL,
                authentication: .apiKey(
                    "test-key",
                    headerName: "Invalid Header"
                )
            )
        )
    }

    func testRejectsAuthorizationCustomHeader() {
        XCTAssertThrowsError(
            try ProviderConfiguration(
                baseURL: baseURL,
                authentication: .customHeaders([
                    "Authorization": "Bearer test-token"
                ])
            )
        )
    }

    func testRejectsContentTypeCustomHeader() {
        XCTAssertThrowsError(
            try ProviderConfiguration(
                baseURL: baseURL,
                authentication: .customHeaders([
                    "Content-Type": "text/plain"
                ])
            )
        )
    }

    func testRejectsDuplicateHeadersIgnoringCase() {
        XCTAssertThrowsError(
            try ProviderConfiguration(
                baseURL: baseURL,
                authentication: .customHeaders([
                    "X-API-Key": "first",
                    "x-api-key": "second"
                ])
            )
        )
    }

    func testRejectsEmptyCustomHeaderValue() {
        XCTAssertThrowsError(
            try ProviderConfiguration(
                baseURL: baseURL,
                authentication: .customHeaders([
                    "X-API-Key": " "
                ])
            )
        )
    }

    // MARK: - Debug Description

    func testDebugDescriptionRedactsCredentials() throws {
        let configuration = try ProviderConfiguration(
            baseURL: baseURL,
            authentication: .bearerToken("secret-token")
        )

        XCTAssertFalse(
            configuration.debugDescription.contains("secret-token")
        )

        XCTAssertTrue(
            configuration.debugDescription.contains("<redacted>")
        )
    }
}
