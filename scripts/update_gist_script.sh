#!/bin/bash

# Script to update GitHub gist with the latest version of create_agent_project.sh
# Usage: ./scripts/update_gist.sh

set -e

GIST_ID="237462baa5bc4114565db4d522925bf4"
SOURCE_FILE="create_agent_project.sh"
GIST_FILENAME="create_agent_project.sh"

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
