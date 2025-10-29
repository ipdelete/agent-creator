#!/bin/bash

# Script to create a new agent-framework project with uv
# Author: Ian Philpot
# Usage: ./create_agent_project.sh <project-name> [--directory <path>]

set -e

if [ -z "$1" ]; then
    echo "Error: Project name is required"
    echo "Usage: ./create_agent_project.sh <project-name> [--directory <path>]"
    exit 1
fi

PROJECT_NAME="$1"
BASE_DIR="."

# Parse optional --directory argument
shift
while [[ $# -gt 0 ]]; do
    case $1 in
        --directory|-d)
            if [ -z "$2" ]; then
                echo "Error: --directory requires a path argument"
                exit 1
            fi
            BASE_DIR="$2"
            shift 2
            ;;
        *)
            echo "Error: Unknown argument '$1'"
            echo "Usage: ./create_agent_project.sh <project-name> [--directory <path>]"
            exit 1
            ;;
    esac
done

PROJECT_DIR="$BASE_DIR/$PROJECT_NAME"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Create base directory if it doesn't exist
if [ ! -d "$BASE_DIR" ]; then
    echo "Creating base directory: $BASE_DIR"
    mkdir -p "$BASE_DIR"
fi

# Check if project directory already exists
if [ -d "$PROJECT_DIR" ]; then
    echo "Error: Directory '$PROJECT_DIR' already exists"
    exit 1
fi

echo "Creating project: $PROJECT_NAME in $PROJECT_DIR"

# Create project directory
mkdir -p "$PROJECT_DIR"
cd "$PROJECT_DIR"

# Pin Python version to 3.11 first
echo "Setting Python version to 3.11..."
uv python pin 3.11

# Initialize uv project
echo "Initializing uv project..."
uv init --no-readme

# Add dependencies
echo "Adding dependencies..."
uv add agent-framework python-dotenv pytest pydantic --prerelease=allow

# Remove the default main.py created by uv init
rm -f main.py

# Create project structure
echo "Creating project structure..."
mkdir -p src/agents
mkdir -p tests
mkdir -p docs

# Create __init__.py files
touch src/__init__.py
touch src/agents/__init__.py
touch tests/__init__.py

# Create .env.template
echo "Creating .env.template..."
cat > .env.template << 'EOF'
# Azure OpenAI Configuration
AZURE_OPENAI_ENDPOINT=https://your-resource.openai.azure.com
AZURE_OPENAI_CHAT_DEPLOYMENT_NAME=gpt-4o-mini
AZURE_OPENAI_API_VERSION=2024-10-21
EOF

# Create .gitignore
echo "Creating .gitignore..."
cat > .gitignore << 'EOF'
# Python
__pycache__/
*.py[cod]
*$py.class
*.so
.Python
build/
develop-eggs/
dist/
downloads/
eggs/
.eggs/
lib/
lib64/
parts/
sdist/
var/
wheels/
*.egg-info/
.installed.cfg
*.egg

# Virtual environments
.venv/
venv/
ENV/
env/

# Environment variables
.env

# Testing
.pytest_cache/
.coverage
htmlcov/

# IDE
.vscode/
.idea/
*.swp
*.swo
*~

# OS
.DS_Store
Thumbs.db
EOF

# Create custom agent
echo "Creating custom agent..."
cat > src/agents/copilot_agent.py << 'EOF'
"""Custom agent that delegates to GitHub Copilot CLI."""
import asyncio
from typing import AsyncGenerator
from agent_framework import BaseAgent, ChatMessage, AgentRunResponse, Role, TextContent


class CopilotAgent(BaseAgent):
    """Agent that uses GitHub Copilot CLI as a subprocess."""
    
    def __init__(self, name: str = "CopilotAgent", description: str = "Delegates to GitHub Copilot CLI"):
        super().__init__(name=name, description=description)
    
    async def run(self, messages: str | ChatMessage | list[ChatMessage]) -> AgentRunResponse:
        """Run the agent with the given messages."""
        # Extract prompt from messages
        prompt = self._extract_prompt(messages)
        
        # Call copilot CLI
        result = await self._call_copilot(prompt)
        
        # Create response message
        response_message = ChatMessage(
            role=Role.ASSISTANT,
            contents=[TextContent(text=result)]
        )
        
        return AgentRunResponse(
            messages=[response_message]
        )
    
    async def run_stream(
        self, messages: str | ChatMessage | list[ChatMessage]
    ) -> AsyncGenerator[AgentRunResponse, None]:
        """Stream the agent response (not implemented for subprocess)."""
        # For simplicity, just yield the complete result
        result = await self.run(messages)
        yield result
    
    def _extract_prompt(self, messages: str | ChatMessage | list[ChatMessage]) -> str:
        """Extract prompt text from various message formats."""
        if isinstance(messages, str):
            return messages
        elif isinstance(messages, ChatMessage):
            return self._extract_text_from_message(messages)
        elif isinstance(messages, list):
            # Get the last user message
            for msg in reversed(messages):
                if msg.role == Role.USER:
                    return self._extract_text_from_message(msg)
            return ""
        return ""
    
    def _extract_text_from_message(self, message: ChatMessage) -> str:
        """Extract text content from a ChatMessage."""
        text_parts = []
        for content in message.contents:
            if isinstance(content, TextContent):
                text_parts.append(content.text)
        return " ".join(text_parts)
    
    async def _call_copilot(self, prompt: str) -> str:
        """Call GitHub Copilot CLI as a subprocess."""
        try:
            # Create subprocess to run copilot CLI
            process = await asyncio.create_subprocess_exec(
                "copilot", "-p", prompt, "--allow-all-tools",
                stdout=asyncio.subprocess.PIPE,
                stderr=asyncio.subprocess.PIPE,
            )
            
            # Wait for completion and get output
            stdout, stderr = await process.communicate()
            
            # Check return code
            if process.returncode != 0:
                error_msg = stderr.decode() if stderr else "Unknown error"
                return f"Error calling copilot CLI: {error_msg}"
            
            return stdout.decode().strip()
            
        except FileNotFoundError:
            return "Error: 'copilot' command not found. Please ensure GitHub Copilot CLI is installed."
        except Exception as e:
            return f"Error executing copilot CLI: {str(e)}"
EOF

# Create main.py
echo "Creating src/main.py..."
cat > src/main.py << 'EOF'
"""Main entry point for the agent application."""
import asyncio
import os
from dotenv import load_dotenv
from agents.copilot_agent import CopilotAgent


async def main():
    """Run the custom agent."""
    # Load environment variables
    load_dotenv()
    
    # Verify Azure OpenAI configuration
    endpoint = os.getenv("AZURE_OPENAI_ENDPOINT")
    deployment = os.getenv("AZURE_OPENAI_CHAT_DEPLOYMENT_NAME")
    
    if not endpoint or not deployment:
        print("Warning: Azure OpenAI environment variables not set.")
        print("Please copy .env.template to .env and configure your values.")
    
    # Create and run the agent
    agent = CopilotAgent()
    
    print(f"Running {agent.name}...")
    prompt = "What is the capital of France?"
    
    result = await agent.run(prompt)
    print(f"\nPrompt: {prompt}")
    print(f"Response: {result.text}")


if __name__ == "__main__":
    asyncio.run(main())
EOF

# Create test file
echo "Creating tests/test_basic.py..."
cat > tests/test_basic.py << 'EOF'
"""Basic tests to verify project setup."""


def test_one_equals_one():
    """Basic sanity test."""
    assert 1 == 1
EOF

# Copy documentation
echo "Copying documentation..."
if [ -f "$SCRIPT_DIR/docs/agent-framework-llm.md" ]; then
    cp "$SCRIPT_DIR/docs/agent-framework-llm.md" docs/
    echo "✓ Documentation copied"
else
    echo "⚠ Warning: Could not find agent-framework-llm.md in $SCRIPT_DIR/docs/"
fi

# Create README
echo "Creating README.md..."
cat > README.md << EOF
# $PROJECT_NAME

Agent Framework project using custom BaseAgent implementation.

## Setup

1. Copy the environment template:
   \`\`\`bash
   cp .env.template .env
   \`\`\`

2. Edit \`.env\` with your Azure OpenAI credentials

3. Ensure GitHub Copilot CLI is installed:
   \`\`\`bash
   gh extension install github/gh-copilot
   \`\`\`

## Usage

Run the agent:
\`\`\`bash
uv run python src/main.py
\`\`\`

## Testing

Run tests:
\`\`\`bash
uv run pytest
\`\`\`

## Project Structure

\`\`\`
$PROJECT_NAME/
├── src/
│   ├── agents/
│   │   └── copilot_agent.py    # Custom BaseAgent implementation
│   └── main.py                  # Application entry point
├── tests/
│   └── test_basic.py            # Test files
├── docs/
│   └── agent-framework-llm.md   # Agent Framework guide
├── .env.template                # Environment variable template
└── pyproject.toml               # Project configuration
\`\`\`

## Documentation

See \`docs/agent-framework-llm.md\` for a comprehensive guide to the Microsoft Agent Framework.
\`\`\`
EOF

echo ""
echo "✅ Project '$PROJECT_NAME' created successfully!"
echo ""
echo "Next steps:"
echo "  1. cd $PROJECT_NAME"
echo "  2. cp .env.template .env"
echo "  3. Edit .env with your Azure OpenAI credentials"
echo "  4. uv run python src/main.py"
echo ""
