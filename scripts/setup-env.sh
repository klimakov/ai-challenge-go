#!/bin/bash

# Setup script for ai-challenge-go
# Creates .env file from .env.example if it doesn't exist

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

echo "🚀 Setting up ai-challenge-go environment..."

# Check if .env exists
if [ -f "$PROJECT_ROOT/.env" ]; then
    echo "✅ .env file already exists"
else
    echo "📝 Creating .env file from .env.example..."
    cp "$PROJECT_ROOT/.env.example" "$PROJECT_ROOT/.env"
    echo "✅ .env file created"
    echo "⚠️  Please edit .env file and set your PERPLEXITY_API_KEY"
fi

# Check if Go is installed
if ! command -v go &> /dev/null; then
    echo "❌ Go is not installed. Please install Go 1.23 or later"
    exit 1
fi

# Check Go version
GO_VERSION=$(go version | cut -d' ' -f3 | sed 's/go//')
REQUIRED_VERSION="1.23"

if [ "$(printf '%s\n' "$REQUIRED_VERSION" "$GO_VERSION" | sort -V | head -n1)" != "$REQUIRED_VERSION" ]; then
    echo "❌ Go version $GO_VERSION is too old. Please install Go 1.23 or later"
    exit 1
fi

echo "✅ Go version $GO_VERSION is compatible"

# Install dependencies
echo "📦 Installing dependencies..."
cd "$PROJECT_ROOT"
go mod tidy

echo "✅ Setup complete!"
echo ""
echo "Next steps:"
echo "1. Edit .env file and set your PERPLEXITY_API_KEY"
echo "2. Run: go run cmd/terminal-chat/main.go"
echo "3. Or build: go build -o terminal-chat cmd/terminal-chat/main.go"
