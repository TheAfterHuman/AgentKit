//
//  MockURLProtocol.swift
//  AgentKit
//
//  Created by Ajay S on 23/11/26.
//

import Foundation

final class MockURLProtocol: URLProtocol, @unchecked Sendable {

    nonisolated(unsafe) static var responseHandler:
        ((URLRequest) -> (HTTPURLResponse, Data))?

    nonisolated(unsafe) static var streamingResponseHandler:
        ((URLRequest, MockURLProtocol) -> Void)?

    nonisolated(unsafe) static var stopLoadingHandler:
        (() -> Void)?

    override class func canInit(with request: URLRequest) -> Bool {
        true
    }

    override class func canonicalRequest(
        for request: URLRequest
    ) -> URLRequest {
        request
    }

    override func startLoading() {

        if let handler = Self.streamingResponseHandler {
            handler(request, self)
            return
        }

        guard let handler = Self.responseHandler else {
            fatalError("Mock response handler not configured.")
        }

        let (response, data) = handler(request)

        send(response: response, data: data)
        finish()
    }

    // MARK: - Mock Response Controls

    func send(
        response: HTTPURLResponse,
        data: Data
    ) {
        client?.urlProtocol(
            self,
            didReceive: response,
            cacheStoragePolicy: .notAllowed
        )

        client?.urlProtocol(self, didLoad: data)
    }

    func finish() {
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {
        Self.stopLoadingHandler?()
    }
    
    func fail(with error: Error) {
        client?.urlProtocol(
            self,
            didFailWithError: error
        )
    }
}
