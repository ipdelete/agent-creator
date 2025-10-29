#!/bin/bash

# Script to update GitHub gist with the latest version of agent-framework-llm.md
# Usage: ./scripts/update_gist_docs.sh

set -e

GIST_ID="9ffdbf8c448b4a25cae86ba25a205248"
SOURCE_FILE="docs/agent-framework-llm.md"
GIST_FILENAME="agent-framework-llm.md"

# Check if source file exists
if [ ! -f "$SOURCE_FILE" ]; then
    echo "Error: Source file '$SOURCE_FILE' not found"
    exit 1
fi

# Check if gh CLI is installed
if ! command -v gh &> /dev/null; then
    echo "Error: GitHub CLI (gh) is not installed"
    echo "Install it with: brew install gh (macOS) or visit https://cli.github.com"
    exit 1
fi

# Check if authenticated with gh
if ! gh auth status &> /dev/null; then
    echo "Error: Not authenticated with GitHub CLI"
    echo "Run: gh auth login"
    exit 1
fi

# Note: If you get a scope error, run: gh auth refresh -h github.com -s gist

echo "Updating gist $GIST_ID with latest $SOURCE_FILE..."

# Update the gist using gh gist edit
gh gist edit "$GIST_ID" "$SOURCE_FILE" -f "$GIST_FILENAME"

if [ $? -eq 0 ]; then
    echo "✅ Gist updated successfully!"
    echo "View at: https://gist.github.com/ianphil/$GIST_ID"
else
    echo "❌ Failed to update gist"
    exit 1
fi
