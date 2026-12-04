import Testing
@testable import AgentKit

struct AgentConfigurationTests {

    @Test
    func defaultConfigurationIsValid() throws {
        let configuration = try AgentConfiguration()

        #expect(configuration.maxIterations == 10)
        #expect(configuration.systemPrompt == nil)
        #expect(configuration.maxConcurrentToolCalls == 3)
    }

    @Test
    func customConfigurationIsValid() throws {
        let configuration = try AgentConfiguration(
            maxIterations: 5,
            systemPrompt: "You are a helpful assistant.",
            maxConcurrentToolCalls: 5
        )

        #expect(configuration.maxIterations == 5)
        #expect(configuration.systemPrompt != nil)
        #expect(configuration.maxConcurrentToolCalls == 5)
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
