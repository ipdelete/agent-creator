# Agent Framework Scaffolding

A project scaffolding tool for creating Microsoft Agent Framework projects with Python and UV package manager.

## Overview

This repository provides a streamlined way to create new agent projects using the Microsoft Agent Framework. Each project is scaffolded with best practices, including custom BaseAgent implementations, testing setup, and Azure OpenAI integration.

## Features

- **Automated Project Setup**: Creates complete project structure with one command
- **Python 3.11**: Pinned Python version for consistency
- **UV Package Manager**: Fast, modern Python package management
- **Custom Agent Template**: Includes CopilotAgent that delegates to GitHub Copilot CLI
- **Testing Ready**: Pre-configured with pytest
- **Environment Management**: .env template for Azure OpenAI configuration
- **Git-Ready**: Comprehensive .gitignore included

## Prerequisites

- Python 3.11 or later
- [UV package manager](https://github.com/astral-sh/uv) installed
- Azure OpenAI service endpoint and deployment
- GitHub Copilot CLI (optional, for the default agent template)

## Creating a New Project

Run the scaffolding script to create a new agent project:

```bash
./create_agent_project.sh <project-name> [--directory <path>]
```

### Examples

Create project in default `src/` directory:
```bash
./create_agent_project.sh my_agent --directory src
```

Create project in current directory:
```bash
./create_agent_project.sh my_agent
```

### What Gets Created

```
<project-name>/
├── src/
│   ├── agents/
│   │   ├── __init__.py
│   │   └── copilot_agent.py    # Custom BaseAgent implementation
│   ├── __init__.py
│   └── main.py                  # Application entry point
├── tests/
│   ├── __init__.py
│   └── test_basic.py            # Basic test suite
├── .env.template                # Environment variable template
├── .gitignore                   # Python/IDE/OS ignores
├── pyproject.toml               # UV project configuration
├── uv.lock                      # Dependency lock file
├── .python-version              # Python 3.11 pin
└── README.md                    # Project documentation
```

## Project Setup After Scaffolding

1. Navigate to your new project:
   ```bash
   cd <project-name>
   ```

2. Copy the environment template:
   ```bash
   cp .env.template .env
   ```

3. Edit `.env` with your Azure OpenAI credentials:
   ```bash
   AZURE_OPENAI_ENDPOINT=https://your-resource.openai.azure.com
   AZURE_OPENAI_CHAT_DEPLOYMENT_NAME=gpt-4o-mini
   AZURE_OPENAI_API_VERSION=2024-10-21
   ```

4. Run your agent:
   ```bash
   uv run python src/main.py
   ```

5. Run tests:
   ```bash
   uv run pytest
   ```

## Repository Structure

```
.
├── src/                         # Project workspace (git-ignored)
│   └── .gitkeep                 # Keeps src/ folder in git
├── docs/                        # Documentation
│   └── agent-framework-llm.md   # Agent Framework guide
├── scripts/                     # Utility scripts
├── create_agent_project.sh      # Project scaffolding script
├── .gitignore                   # Repository-level ignores
└── README.md                    # This file
```

## Included Dependencies

Each scaffolded project includes:
- **agent-framework**: Microsoft Agent Framework
- **python-dotenv**: Environment variable management
- **pytest**: Testing framework
- **pydantic**: Data validation

## Customizing Your Agent

The scaffolded `CopilotAgent` is a starting point. You can:

1. **Modify the existing agent** in `src/agents/copilot_agent.py`
2. **Create new agents** by extending `BaseAgent` or implementing `AgentProtocol`
3. **Add tools** using the `@ai_function` decorator
4. **Integrate Azure OpenAI** using `AzureOpenAIChatClient`

See `docs/agent-framework-llm.md` for detailed framework documentation.

## Resources

- [Microsoft Agent Framework Documentation](https://learn.microsoft.com/en-us/agent-framework/)
- [Agent Framework GitHub](https://github.com/microsoft/agent-framework)
- [UV Documentation](https://github.com/astral-sh/uv)

## License

This scaffolding tool is provided as-is for creating Microsoft Agent Framework projects.