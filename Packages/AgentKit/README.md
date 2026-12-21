# AgentKit

**A model-agnostic Swift SDK for integrating AI agents into native iOS applications.**

AgentKit provides the foundation for embedding AI agents into existing iOS apps. It handles LLM communication, tool execution, and agent orchestration through a native Swift API.

The goal is to make AI agents easier to integrate into mobile applications while giving developers control over the capabilities their agents can access.

> **Status:** Active development. The core agent runtime and provider infrastructure are implemented. Native UI observation and interaction are planned.

## Why AgentKit?

Integrating an AI agent into an existing application involves more than connecting an LLM API.

Developers need to handle:
- Communication with different LLM providers.
- Tool definitions and execution.
- Multi-step reasoning and execution loops.
- Concurrent tool calls.
- Error handling and cancellation.
- Consistent execution across different providers.

AgentKit aims to provide these capabilities through a reusable, provider-independent SDK.

## Current Features

- **Model-agnostic architecture:** Provider abstraction with normalized request and response models.
- **Chat Completions integration:** Support for compatible APIs through a reusable provider implementation.
- **Agent runtime:** Multi-round reasoning and tool execution.
- **Developer tools:** Register application-specific tools with typed asynchronous handlers.
- **Action resolution:** Unified resolution of developer tools and future AgentKit capabilities.
- **Concurrent execution:** Configurable concurrency limits with deterministic tool-result ordering.
- **Streaming:** Provider-level streaming for text and tool-call events.
- **Cancellation:** Async cancellation propagation.
- **Error handling:** Structured provider, tool, and runtime errors.

## Architecture

```text
                 Agent
                   |
              AgentRuntime
                   |
             ActionResolver
                   |
          +--------+--------+
          |                 |
     Developer Tools   AgentKit Capabilities
          |                 |
          +--------+--------+
                   |
              Execution
                   |
              AgentResponse
```

The provider layer is independent of the agent runtime:

```text
              AgentRuntime
                   |
               LLMProvider
                   |
          ChatCompletionsProvider
                   |
              HTTPTransport
                   |
              LLM Provider
```

Developers provide application-specific tools, while AgentKit manages the agent execution lifecycle.

## Requirements

- Swift 6.4+
- iOS 17+
- macOS 13+

## Project Structure

```text
AgentKit/
├── .gitignore
├── Examples/
│   └── GroqLiveTest/
│       ├── Package.swift
│       ├── Sources/
│       │   └── GroqLiveTest/
│       │       └── main.swift
│       └── Tests/
│           └── GroqLiveTestTests/
│               └── GroqLiveTestTests.swift
│
└── Packages/
    └── AgentKit/
        ├── README.md
        ├── Package.swift
        ├── Sources/
        │   └── AgentKit/
        │       ├── AgentKit.swift
        │       ├── Agent/
        │       ├── Core/
        │       ├── Tools/
        │       ├── Providers/
        │       ├── Execution/
        │       ├── Context/
        │       ├── Discovery/
        │       ├── Planning/
        │       ├── UIInteraction/
        │       ├── Memory/
        │       └── Permissions/
        └── Tests/
            └── AgentKitTests/
                ├── Core/
                ├── Providers/
                └── [test files]
```

## Example

The following illustrates the current public API.

```swift
import AgentKit
import Foundation

let providerConfiguration = try ProviderConfiguration(
    baseURL: URL(
        string: "https://api.groq.com/openai/v1"
    )!,
    authentication: .bearerToken(apiKey)
)

let provider = ChatCompletionsProvider(
    configuration: providerConfiguration
)

let registry = ToolRegistry()

let addNumbers = try DeveloperTool(
    name: "add_numbers",
    description: "Adds two integers.",
    parameters: .object([
        "type": .string("object"),
        "properties": .object([
            "a": .object([
                "type": .string("integer")
            ]),
            "b": .object([
                "type": .string("integer")
            ])
        ]),
        "required": .array([
            .string("a"),
            .string("b")
        ])
    ])
) { arguments in

    guard case .integer(let a)? = arguments["a"],
          case .integer(let b)? = arguments["b"] else {
        throw ToolError.invalidArguments(
            "Expected integer arguments."
        )
    }

    return .integer(a + b)
}

try await registry.register(addNumbers)

let agent = try Agent(
    provider: provider,
    model: "openai/gpt-oss-120b",
    tools: registry
)

let response = try await agent.run(
    "Calculate 17 + 25 using the add_numbers tool."
)

print(response.text)
```

## Testing

Run the test suite from the package directory:

```bash
cd Packages/AgentKit
swift test
```

The project includes unit and integration-oriented tests covering:

- Agent runtime orchestration.
- Tool registration and execution.
- Action resolution.
- Concurrent execution and ordering.
- Cancellation propagation.
- Provider request and response handling.
- Streaming event decoding.
- Error handling.

### Live Provider Validation

The `Examples/GroqLiveTest` example validates integration against Groq.

It covers:
- Text generation.
- Tool calling.
- Text streaming.
- Tool-call streaming.
- End-to-end agent execution.

Configure the API key through an environment variable:

```bash
export GROQ_API_KEY="your-api-key"
```

Run the example from its directory:

```bash
cd Examples/GroqLiveTest
swift run
```

## Roadmap

| Capability | Status |
|---|---|
| SDK foundation | Implemented |
| Provider abstraction | Implemented |
| Developer tool execution | Implemented |
| Agent runtime | Implemented |
| Action resolution | Implemented |
| Screen context and UI observation | Planned |
| Native UI interaction | Planned |
| Multi-step planning and replanning | Planned |
| Permissions and approval | Planned |
| Execution verification and recovery | Planned |
| Conversation state and memory | Planned |
| Demo application | Planned |

## Design Principles

- Native Swift APIs.
- Provider independence.
- Swift concurrency and structured execution.
- Explicit developer control over application capabilities.
- Modular and extensible architecture.
- Reliable, observable execution.

## License

License and distribution details will be added before the first public release.
