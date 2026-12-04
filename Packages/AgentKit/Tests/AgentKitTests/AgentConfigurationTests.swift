import Testing
@testable import AgentKit

@Test func example() async throws {
    // Write your test here and use APIs like `#expect(...)` to check expected conditions.
    // Swift Testing Documentation
    // https://developer.apple.com/documentation/testing
}

import Testing
@testable import AgentKit

struct AgentConfigurationTests {

    @Test
    func defaultConfigurationIsValid() throws {
        let configuration = try AgentConfiguration()

        #expect(configuration.maxIterations == 10)
        #expect(configuration.requestTimeout == .seconds(30))
        #expect(configuration.systemPrompt == nil)
    }

    @Test
    func customConfigurationIsValid() throws {
        let configuration = try AgentConfiguration(
            maxIterations: 5,
            requestTimeout: .seconds(60),
            systemPrompt: "You are a helpful assistant."
        )

        #expect(configuration.maxIterations == 5)
        #expect(configuration.requestTimeout == .seconds(60))
        #expect(configuration.systemPrompt != nil)
    }

    @Test
    func zeroIterationsThrowsError() {
        #expect(throws: AgentError.self) {
            try AgentConfiguration(maxIterations: 0)
        }
    }

    @Test
    func negativeIterationsThrowsError() {
        #expect(throws: AgentError.self) {
            try AgentConfiguration(maxIterations: -1)
        }
    }

    @Test
    func zeroTimeoutThrowsError() {
        #expect(throws: AgentError.self) {
            try AgentConfiguration(
                requestTimeout: .zero
            )
        }
    }

    @Test
    func negativeTimeoutThrowsError() {
        #expect(throws: AgentError.self) {
            try AgentConfiguration(
                requestTimeout: .seconds(-1)
            )
        }
    }
    
    @Test
    func defaultMaxConcurrentToolCallsIsThree() throws {
        let configuration = try AgentConfiguration()

        #expect(configuration.maxConcurrentToolCalls == 3)
    }

    @Test
    func customMaxConcurrentToolCallsIsValid() throws {
        let configuration = try AgentConfiguration(
            maxConcurrentToolCalls: 5
        )

        #expect(configuration.maxConcurrentToolCalls == 5)
    }

    @Test
    func zeroConcurrentToolCallsThrowsError() {
        #expect(throws: AgentError.self) {
            try AgentConfiguration(maxConcurrentToolCalls: 0)
        }
    }

    @Test
    func negativeConcurrentToolCallsThrowsError() {
        #expect(throws: AgentError.self) {
            try AgentConfiguration(maxConcurrentToolCalls: -1)
        }
    }
}
