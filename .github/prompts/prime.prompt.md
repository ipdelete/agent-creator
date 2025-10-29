---
agent: Prime agent context
model: Claude Haiku 4.5 (copilot)
tools: ['runCommands', 'runTasks', 'edit', 'runNotebooks', 'search', 'new', 'extensions', 'todos', 'runSubagent', 'usages', 'vscodeAPI', 'problems', 'changes', 'testFailure', 'openSimpleBrowser', 'fetch', 'githubRepo']
description: Analyze project structure and list projects under src/
---

# Prime Project Analysis

Run `git ls-files` to list all tracked files in the repository.

Read the documentation at @docs/agent-framework-llm.md to understand the agent framework.

Then, review the structure and report a tree-like view of all project names found under `src/`:

```
src/
├── chat_agent/
└── [other projects]
```

For each project, provide:
- Project name

Present the findings in a clear, organized tree view format.
