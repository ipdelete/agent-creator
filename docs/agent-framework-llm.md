# Agent Framework LLM Guide

This guide covers how to setup and build agents using the Microsoft Agent Framework with Azure OpenAI.

## Prerequisites

- Python 3.10 or later
- Azure OpenAI service endpoint and deployment configured
- Azure CLI installed and authenticated
- User has Cognitive Services OpenAI User or Contributor roles

## Installation

```bash
pip install agent-framework
```

The package includes OpenTelemetry dependencies for observability:
- `opentelemetry-api`, `opentelemetry-sdk`
- `azure-monitor-opentelemetry`, `azure-monitor-opentelemetry-exporter`
- `opentelemetry-exporter-otlp-proto-grpc`
- `opentelemetry-semantic-conventions-ai`

## Creating and Running an Agent

### Basic Agent Setup

**Using AzureOpenAIChatClient with create_agent:**
```python
import asyncio
from agent_framework.azure import AzureOpenAIChatClient
from azure.identity import AzureCliCredential

# Create agent
agent = AzureOpenAIChatClient(credential=AzureCliCredential()).create_agent(
    instructions="You are good at telling jokes.",
    name="Joker"
)

# Run agent
async def main():
    result = await agent.run("Tell me a joke about a pirate.")
    print(result.text)

asyncio.run(main())
```

**Using ChatAgent directly:**
```python
from agent_framework import ChatAgent
from agent_framework.azure import AzureOpenAIChatClient
from azure.identity import AzureCliCredential

# Create chat client
chat_client = AzureOpenAIChatClient(
    credential=AzureCliCredential(),
    deployment_name="gpt-4o-mini",
    endpoint="https://your-resource.openai.azure.com"
)

# Create agent with chat client
agent = ChatAgent(
    chat_client=chat_client,
    instructions="You are good at telling jokes.",
    name="Joker",
    description="A helpful joke-telling assistant"
)

async def main():
    result = await agent.run("Tell me a joke about a pirate.")
    print(result.text)

asyncio.run(main())
```

### Streaming Responses

```python
async def main():
    async for update in agent.run_stream("Tell me a joke about a pirate."):
        if update.text:
            print(update.text, end="", flush=True)
    print()

asyncio.run(main())
```

### Using ChatMessage Objects

```python
from agent_framework import ChatMessage, TextContent, UriContent, Role

# Single message with multimodal content
message = ChatMessage(
    role=Role.USER,
    contents=[
        TextContent(text="Tell me a joke about this image?"),
        UriContent(uri="https://example.org/image.jpg", media_type="image/jpeg")
    ]
)

result = await agent.run(message)
print(result.text)
```

### Advanced Agent Configuration

The `ChatAgent` class supports extensive configuration options:

```python
from agent_framework import ChatAgent
from agent_framework.azure import AzureOpenAIChatClient

agent = ChatAgent(
    chat_client=chat_client,
    instructions="You are a helpful assistant.",
    name="MyAgent",
    description="A general purpose assistant",
    # Generation parameters
    temperature=0.7,
    max_tokens=1000,
    top_p=0.9,
    frequency_penalty=0.0,
    presence_penalty=0.0,
    seed=42,  # For reproducible outputs
    # Tool configuration
    tools=[tool1, tool2],
    tool_choice="auto",  # Can be "auto", "required", "none", or specific tool
    # Response format
    response_format=None,  # Can be a Pydantic model for structured output
    # Metadata and tracking
    metadata={"user_id": "123", "session": "abc"},
    user="user-123",
    # Advanced options
    context_providers=[context_provider],  # Add context to agent runs
    middleware=[middleware],  # Intercept agent/function invocations
    chat_message_store_factory=custom_store_factory  # Custom message storage
)
```

**Key Parameters:**
- **temperature** (0.0-2.0): Controls randomness. Lower = more focused, higher = more creative
- **max_tokens**: Maximum tokens to generate in response
- **top_p** (0.0-1.0): Nucleus sampling probability
- **frequency_penalty** (-2.0 to 2.0): Reduces repetition of token sequences
- **presence_penalty** (-2.0 to 2.0): Encourages talking about new topics
- **seed**: For reproducible outputs across runs
- **tool_choice**: Control tool usage - "auto" (default), "required", "none", or dict for specific tool
- **response_format**: Pydantic model for structured/typed responses
- **metadata**: Additional data attached to requests
- **context_providers**: Inject dynamic context into agent runs
- **middleware**: Intercept and modify agent/function invocations

## Conversation Threads

Threads maintain conversation state and message history across multiple interactions.

### Creating and Using Threads

```python
from agent_framework import ChatAgent

# Create a new thread
thread = agent.get_new_thread()

# Multi-turn conversation
async def main():
    # First interaction
    response1 = await agent.run("What's the capital of France?", thread=thread)
    print(response1.text)  # "The capital of France is Paris."
    
    # Follow-up using same thread - agent remembers context
    response2 = await agent.run("What's the population?", thread=thread)
    print(response2.text)  # Will answer about Paris's population

asyncio.run(main())
```

### Thread Persistence

```python
# Serialize thread for later use
serialized = await thread.serialize()

# Store serialized thread (e.g., in database)
save_to_database(user_id, serialized)

# Later: restore thread
restored_thread = await agent.deserialize_thread(serialized)

# Continue conversation
response = await agent.run("Continue our conversation", thread=restored_thread)
```

### Service-Managed Threads

For agents that support service-side thread management:

```python
# Create thread with service ID
thread = agent.get_new_thread(service_thread_id="thread-123")

# Service manages the thread state
response = await agent.run("Hello", thread=thread)
```

## Function Tools

Function tools allow agents to call custom code when needed.

### Simple Function Tool

```python
from typing import Annotated
from pydantic import Field

def get_weather(
    location: Annotated[str, Field(description="The location to get the weather for.")],
) -> str:
    """Get the weather for a given location."""
    return f"The weather in {location} is cloudy with a high of 15°C."
```

### Using the ai_function Decorator

```python
from agent_framework import ai_function

@ai_function(name="weather_tool", description="Retrieves weather information")
def get_weather(
    location: Annotated[str, Field(description="The location to get the weather for.")],
) -> str:
    return f"The weather in {location} is cloudy with a high of 15°C."
```

If `name` and `description` are omitted, the framework uses the function's name and docstring.

### Creating Agent with Tools

```python
agent = AzureOpenAIChatClient(credential=AzureCliCredential()).create_agent(
    instructions="You are a helpful assistant",
    tools=get_weather
)

# Run agent with tool
result = await agent.run("What is the weather like in Amsterdam?")
print(result.text)
```

### Multiple Function Tools with Class

```python
class WeatherTools:
    def __init__(self):
        self.last_location = None

    def get_weather(
        self,
        location: Annotated[str, Field(description="The location to get the weather for.")],
    ) -> str:
        """Get the weather for a given location."""
        self.last_location = location
        return f"The weather in {location} is cloudy with a high of 15°C."

    def get_weather_details(self) -> str:
        """Get detailed weather for the last requested location."""
        if self.last_location is None:
            return "No location specified yet."
        return f"Detailed weather in {self.last_location}: cloudy, high 15°C, low 7°C, 60% humidity."

# Create agent with multiple tools
tools = WeatherTools()
agent = AzureOpenAIChatClient(credential=AzureCliCredential()).create_agent(
    instructions="You are a helpful assistant",
    tools=[tools.get_weather, tools.get_weather_details]
)
```

### Using Agents as Tools

Agents can be wrapped as tools for use by other agents:

```python
# Create a specialized agent
weather_agent = ChatAgent(
    chat_client=chat_client,
    name="WeatherAgent",
    description="Provides weather information",
    instructions="You are a weather expert. Provide accurate weather information."
)

# Convert agent to a tool
weather_tool = weather_agent.as_tool(
    name="get_weather_info",
    description="Get weather information for a location",
    arg_name="query",
    arg_description="The location or weather query"
)

# Use the agent-tool in another agent
main_agent = ChatAgent(
    chat_client=chat_client,
    name="MainAgent",
    instructions="You are a helpful assistant with access to weather information.",
    tools=[weather_tool]
)

# Main agent can now delegate to weather agent
result = await main_agent.run("What's the weather in Tokyo?")
```

## Custom Agents

### Using BaseAgent

Extend `BaseAgent` for custom agent implementations:

```python
from agent_framework import (
    BaseAgent,
    AgentRunResponse,
    AgentRunResponseUpdate,
    AgentThread,
    ChatMessage,
    Role,
    TextContent,
)
from collections.abc import AsyncIterable
from typing import Any
import asyncio


class EchoAgent(BaseAgent):
    """A custom agent that echoes user messages with a prefix."""

    echo_prefix: str = "Echo: "

    def __init__(
        self,
        *,
        name: str | None = None,
        description: str | None = None,
        echo_prefix: str = "Echo: ",
        **kwargs: Any,
    ) -> None:
        super().__init__(
            name=name,
            description=description,
            echo_prefix=echo_prefix,
            **kwargs,
        )

    async def run(
        self,
        messages: str | ChatMessage | list[str] | list[ChatMessage] | None = None,
        *,
        thread: AgentThread | None = None,
        **kwargs: Any,
    ) -> AgentRunResponse:
        """Execute the agent and return a complete response."""
        normalized_messages = self._normalize_messages(messages)

        if not normalized_messages:
            response_message = ChatMessage(
                role=Role.ASSISTANT,
                contents=[TextContent(text="Hello! I'm a custom echo agent.")],
            )
        else:
            last_message = normalized_messages[-1]
            echo_text = f"{self.echo_prefix}{last_message.text or '[Non-text message]'}"
            response_message = ChatMessage(
                role=Role.ASSISTANT,
                contents=[TextContent(text=echo_text)]
            )

        if thread is not None:
            await self._notify_thread_of_new_messages(thread, normalized_messages, response_message)

        return AgentRunResponse(messages=[response_message])

    async def run_stream(
        self,
        messages: str | ChatMessage | list[str] | list[ChatMessage] | None = None,
        *,
        thread: AgentThread | None = None,
        **kwargs: Any,
    ) -> AsyncIterable[AgentRunResponseUpdate]:
        """Execute the agent and yield streaming response updates."""
        normalized_messages = self._normalize_messages(messages)

        if not normalized_messages:
            response_text = "Hello! I'm a custom echo agent."
        else:
            last_message = normalized_messages[-1]
            response_text = f"{self.echo_prefix}{last_message.text or '[Non-text message]'}"

        # Simulate streaming word by word
        words = response_text.split()
        for i, word in enumerate(words):
            chunk_text = f" {word}" if i > 0 else word
            yield AgentRunResponseUpdate(
                contents=[TextContent(text=chunk_text)],
                role=Role.ASSISTANT,
            )
            await asyncio.sleep(0.1)

        # Notify thread of complete response
        if thread is not None:
            complete_response = ChatMessage(
                role=Role.ASSISTANT,
                contents=[TextContent(text=response_text)]
            )
            await self._notify_thread_of_new_messages(thread, normalized_messages, complete_response)
```

**Key BaseAgent Helper Methods:**
- `_normalize_messages()`: Converts input to standardized message list
- `_notify_thread_of_new_messages()`: Updates conversation thread with new messages

### Implementing AgentProtocol Directly

For full control, implement the `AgentProtocol` protocol:

```python
from agent_framework import AgentProtocol, AgentRunResponse, AgentRunResponseUpdate, AgentThread, ChatMessage
from collections.abc import AsyncIterable
from typing import Any

class MyCustomAgent(AgentProtocol):
    """A custom agent implementing AgentProtocol directly."""

    @property
    def id(self) -> str:
        """Returns the ID of the agent."""
        ...

    async def run(
        self,
        messages: str | ChatMessage | list[str] | list[ChatMessage] | None = None,
        *,
        thread: AgentThread | None = None,
        **kwargs: Any,
    ) -> AgentRunResponse:
        """Execute the agent and return a complete response."""
        ...

    def run_stream(
        self,
        messages: str | ChatMessage | list[str] | list[ChatMessage] | None = None,
        *,
        thread: AgentThread | None = None,
        **kwargs: Any,
    ) -> AsyncIterable[AgentRunResponseUpdate]:
        """Execute the agent and yield streaming response updates."""
        ...
```

## Observability

### Setup Observability

Enable OpenTelemetry tracing and metrics for agents.

**Environment Variables (simplest):**
```bash
export ENABLE_OTEL=true
export ENABLE_SENSITIVE_DATA=true
export OTLP_ENDPOINT=http://localhost:4317
```

```python
from agent_framework.observability import setup_observability

setup_observability()  # Reads from environment variables
```

**Programmatic Configuration:**
## Context Providers

Context providers inject dynamic information into agent runs, useful for RAG patterns, user data, or session information.

```python
from agent_framework import ContextProvider

class DatabaseContextProvider(ContextProvider):
    """Provides user-specific context from database."""
    
    async def get_context(self, context_variables: dict) -> str:
        user_id = context_variables.get("user_id")
        user_data = await fetch_user_data(user_id)
        return f"User preferences: {user_data}"

# Add to agent
agent = ChatAgent(
    chat_client=chat_client,
    instructions="Personalize responses based on user context.",
    context_providers=[DatabaseContextProvider()]
)
```

## Middleware

Middleware intercepts agent and function calls for logging, validation, or modification.

```python
from agent_framework import AgentRunContext

async def logging_middleware(context: AgentRunContext, next_fn):
    """Log all agent invocations."""
    print(f"Agent {context.agent.name} called with: {context.messages}")
    await next_fn(context)
    print(f"Agent {context.agent.name} completed")

agent = ChatAgent(
    chat_client=chat_client,
    middleware=[logging_middleware]
)
```

## Environment Variables

Common environment variables for configuration:

**Azure OpenAI:**
- `AZURE_OPENAI_ENDPOINT`: Your Azure OpenAI endpoint
- `AZURE_OPENAI_CHAT_DEPLOYMENT_NAME`: Chat model deployment name
- `AZURE_OPENAI_API_KEY`: API key (optional if using credential)
- `AZURE_OPENAI_API_VERSION`: API version (default: "2024-10-21")

**OpenAI:**
- `OPENAI_API_KEY`: Your OpenAI API key
- `OPENAI_CHAT_MODEL_ID`: Model ID (e.g., "gpt-4o", "gpt-4o-mini")

**Azure AI:**
- `AZURE_AI_PROJECT_ENDPOINT`: Azure AI project endpoint
- `AZURE_AI_MODEL_DEPLOYMENT_NAME`: Model deployment name

**Observability:**
- `ENABLE_OTEL`: Enable OpenTelemetry (true/false)
- `ENABLE_SENSITIVE_DATA`: Include prompts/responses in traces (true/false)
- `OTLP_ENDPOINT`: OTLP endpoint (e.g., http://localhost:4317)
- `APPLICATIONINSIGHTS_CONNECTION_STRING`: Azure Application Insights connection string

## Additional Resources

- [Agent Framework Documentation](https://learn.microsoft.com/en-us/agent-framework/)
- [Agent Observability User Guide](https://learn.microsoft.com/en-us/agent-framework/user-guide/agents/agent-observability)
- [Getting Started Samples](https://github.com/microsoft/agent-framework/tree/main/python/samples/getting_started)
- [Observability Samples](https://github.com/microsoft/agent-framework/tree/main/python/samples/getting_started/observability)
- [OpenTelemetry Semantic Conventions for GenAI](https://opentelemetry.io/docs/specs/semconv/gen-ai/gen-ai-agent-spans/)
    applicationinsights_connection_string="InstrumentationKey=your_key"
)
```

**Custom Exporters:**
```python
from agent_framework.observability import setup_observability
from opentelemetry.exporter.otlp.proto.grpc.trace_exporter import OTLPSpanExporter
from opentelemetry.sdk.trace.export import ConsoleSpanExporter

custom_exporters = [
    OTLPSpanExporter(endpoint="http://localhost:4317"),
    ConsoleSpanExporter()
]

setup_observability(exporters=custom_exporters, enable_sensitive_data=True)
```

### setup_observability Parameters

- **`enable_otel`** (bool): Enable OpenTelemetry. Default `False` with env vars, `True` programmatically. Env: `ENABLE_OTEL=true`
- **`enable_sensitive_data`** (bool): Include prompts/responses in traces. Default `False`. Env: `ENABLE_SENSITIVE_DATA=true`
- **`otlp_endpoint`** (str): OTLP endpoint URL (e.g., `http://localhost:4317`). Env: `OTLP_ENDPOINT`
- **`applicationinsights_connection_string`** (str): Azure Application Insights connection string. Env: `APPLICATIONINSIGHTS_CONNECTION_STRING`
- **`vs_code_extension_port`** (int): Port for VS Code extensions. Default `4317`. Env: `VS_CODE_EXTENSION_PORT`
- **`exporters`** (list): Custom exporters for advanced scenarios

### Custom Spans and Metrics

```python
from agent_framework.observability import get_tracer, get_meter

tracer = get_tracer()
meter = get_meter()

with tracer.start_as_current_span("my_custom_span"):
    # Your code here
    pass

counter = meter.create_counter("my_custom_counter")
counter.add(1, {"key": "value"})
```

### Agent with Observability

```python
from agent_framework import ChatAgent
from agent_framework.azure import AzureOpenAIChatClient
from azure.identity import AzureCliCredential
from agent_framework.observability import setup_observability

# Enable telemetry
setup_observability(enable_sensitive_data=True)

# Create agent - telemetry automatically enabled
agent = ChatAgent(
    chat_client=AzureOpenAIChatClient(
        credential=AzureCliCredential(),
        model="gpt-4o-mini"
    ),
    name="Joker",
    instructions="You are good at telling jokes."
)

result = await agent.run("Tell me a joke about a pirate.")
print(result.text)
```

### Telemetry Output

**Automatically Created Spans:**
- **`invoke_agent <agent_name>`**: Top-level span with agent ID, name, instructions
- **`chat <model_name>`**: Chat model calls with prompt/response (when `enable_sensitive_data=True`) and token usage
- **`execute_tool <function_name>`**: Function tool calls with arguments/results (when `enable_sensitive_data=True`)

**Metrics:**
- `gen_ai.client.operation.duration` (histogram): Operation duration in seconds
- `gen_ai.client.token.usage` (histogram): Token usage
- `agent_framework.function.invocation.duration` (histogram): Function execution duration

### Azure AI Foundry Integration

```python
from agent_framework.azure import AzureAIAgentClient
from azure.identity import AzureCliCredential

agent_client = AzureAIAgentClient(
    credential=AzureCliCredential(),
    project_endpoint="https://<your-project>.foundry.azure.com"
)

# Auto-configure with Application Insights
await agent_client.setup_azure_ai_observability()
```

## Context Providers

Context providers inject dynamic information into agent runs, useful for RAG patterns, user data, or session information.

```python
from agent_framework import ContextProvider

class DatabaseContextProvider(ContextProvider):
    """Provides user-specific context from database."""
    
    async def get_context(self, context_variables: dict) -> str:
        user_id = context_variables.get("user_id")
        user_data = await fetch_user_data(user_id)
        return f"User preferences: {user_data}"

# Add to agent
agent = ChatAgent(
    chat_client=chat_client,
    instructions="Personalize responses based on user context.",
    context_providers=[DatabaseContextProvider()]
)
```

## Middleware

Middleware intercepts agent and function calls for logging, validation, or modification.

```python
from agent_framework import AgentRunContext

async def logging_middleware(context: AgentRunContext, next_fn):
    """Log all agent invocations."""
    print(f"Agent {context.agent.name} called with: {context.messages}")
    await next_fn(context)
    print(f"Agent {context.agent.name} completed")

agent = ChatAgent(
    chat_client=chat_client,
    middleware=[logging_middleware]
)
```

## Environment Variables

Common environment variables for configuration:

**Azure OpenAI:**
- `AZURE_OPENAI_ENDPOINT`: Your Azure OpenAI endpoint
- `AZURE_OPENAI_CHAT_DEPLOYMENT_NAME`: Chat model deployment name
- `AZURE_OPENAI_API_KEY`: API key (optional if using credential)
- `AZURE_OPENAI_API_VERSION`: API version (default: "2024-10-21")

**OpenAI:**
- `OPENAI_API_KEY`: Your OpenAI API key
- `OPENAI_CHAT_MODEL_ID`: Model ID (e.g., "gpt-4o", "gpt-4o-mini")

**Azure AI:**
- `AZURE_AI_PROJECT_ENDPOINT`: Azure AI project endpoint
- `AZURE_AI_MODEL_DEPLOYMENT_NAME`: Model deployment name

**Observability:**
- `ENABLE_OTEL`: Enable OpenTelemetry (true/false)
- `ENABLE_SENSITIVE_DATA`: Include prompts/responses in traces (true/false)
- `OTLP_ENDPOINT`: OTLP endpoint (e.g., http://localhost:4317)
- `APPLICATIONINSIGHTS_CONNECTION_STRING`: Azure Application Insights connection string


## Custom Chat Client

To create a custom chat client (e.g., for a different LLM provider or custom backend), implement the `ChatClientProtocol`:

### Required Protocol Implementation

```python
from typing import AsyncGenerator
from agent_framework import ChatClientProtocol, ChatMessage, ChatResponse, ChatResponseUpdate, Role, TextContent

class MyCustomChatClient(ChatClientProtocol):
    """Custom chat client implementation."""
    
    def __init__(self, model: str = "my-model"):
        self.model = model
    
    async def get_response(
        self,
        messages: list[ChatMessage],
        **kwargs
    ) -> ChatResponse:
        """Get chat completion response.
        
        Args:
            messages: List of chat messages
            **kwargs: Additional arguments (tools, temperature, etc.)
            
        Returns:
            ChatResponse with the result
        """
        # Extract prompt from messages
        prompt = self._extract_last_user_message(messages)
        
        # Call your custom LLM/backend
        result_text = await self._call_backend(prompt)
        
        # Create response message
        response_message = ChatMessage(
            role=Role.ASSISTANT,
            contents=[TextContent(text=result_text)]
        )
        
        # Return ChatResponse with messages list and model_id
        return ChatResponse(
            messages=[response_message],
            model_id=self.model
        )
    
    async def get_streaming_response(
        self,
        messages: list[ChatMessage],
        **kwargs
    ) -> AsyncGenerator[ChatResponseUpdate, None]:
        """Stream chat completion response.
        
        Args:
            messages: List of chat messages
            **kwargs: Additional arguments
            
        Yields:
            ChatResponseUpdate chunks
        """
        # For non-streaming backends, convert complete response
        result = await self.get_response(messages, **kwargs)
        
        yield ChatResponseUpdate(
            text=result.text,
            role=Role.ASSISTANT,
            model_id=self.model
        )
    
    def _extract_last_user_message(self, messages: list[ChatMessage]) -> str:
        """Helper to extract text from last user message."""
        for msg in reversed(messages):
            if msg.role == Role.USER:
                text_parts = []
                for content in msg.contents:
                    if isinstance(content, TextContent):
                        text_parts.append(content.text)
                return " ".join(text_parts)
        return ""
    
    async def _call_backend(self, prompt: str) -> str:
        """Implement your backend call here."""
        # Your custom implementation
        pass
```

### Using Custom Chat Client

```python
from agent_framework import ChatAgent

# Create your custom chat client
chat_client = MyCustomChatClient(model="my-custom-model")

# Use it with ChatAgent
agent = ChatAgent(
    chat_client=chat_client,
    name="CustomAgent",
    instructions="You are a helpful assistant."
)

# Run the agent
result = await agent.run("Hello!")
print(result.text)
```

### Key Points

- **Protocol name**: Use `ChatClientProtocol`, not `ChatClient`
- **Method names**: 
  - `get_response()` (not `get_chat_completion_async()`)
  - `get_streaming_response()` (not `get_chat_completion_stream_async()`)
- **Response types**:
  - Non-streaming returns `ChatResponse` (not `ChatCompletionResponse`)
  - Streaming yields `ChatResponseUpdate`
- **Response format**:
  - Use `messages=[response_message]` (list of messages)
  - Use `model_id=` (not `model=`)
- **Message construction**: Responses must include `ChatMessage` with `Role.ASSISTANT` and `TextContent`
## Additional Resources

- [Agent Framework Documentation](https://learn.microsoft.com/en-us/agent-framework/)
- [Agent Observability User Guide](https://learn.microsoft.com/en-us/agent-framework/user-guide/agents/agent-observability)
- [Getting Started Samples](https://github.com/microsoft/agent-framework/tree/main/python/samples/getting_started)
- [Observability Samples](https://github.com/microsoft/agent-framework/tree/main/python/samples/getting_started/observability)
- [OpenTelemetry Semantic Conventions for GenAI](https://opentelemetry.io/docs/specs/semconv/gen-ai/gen-ai-agent-spans/)
