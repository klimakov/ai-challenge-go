.PHONY: help day1-build day1-run day1-test day1-clean

# Default target
.DEFAULT_GOAL := help

# Help target
help: ## Show this help message
	@echo "AI Challenge Go - Available targets:"
	@echo ""
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-20s\033[0m %s\n", $$1, $$2}'
	@echo ""
	@echo "Day-specific targets:"
	@echo "  day1-build         Build Day 1 application"
	@echo "  day1-run           Run Day 1 application"
	@echo "  day1-test          Test Day 1 application"
	@echo "  day1-clean         Clean Day 1 artifacts"
	@echo ""
	@echo "Example usage:"
	@echo "  make day1-build    # Build Day 1"
	@echo "  make day1-run      # Run Day 1"

# Day 1 targets
day1-build: ## Build Day 1 application
	@echo "🔨 Building Day 1..."
	@cd day_01/terminal-chat && make build

day1-run: ## Run Day 1 application
	@echo "🚀 Running Day 1..."
	@cd day_01/terminal-chat && make run

day1-test: ## Test Day 1 application
	@echo "🧪 Testing Day 1..."
	@cd day_01/terminal-chat && make test

day1-clean: ## Clean Day 1 artifacts
	@echo "🧹 Cleaning Day 1..."
	@cd day_01/terminal-chat && make clean

# All days
build-all: day1-build ## Build all applications
	@echo "✅ All applications built"

test-all: day1-test ## Test all applications
	@echo "✅ All tests completed"

clean-all: day1-clean ## Clean all artifacts
	@echo "✅ All artifacts cleaned"

# Project info
info: ## Show project information
	@echo "📋 AI Challenge Go - Project Information:"
	@echo "  Go version: $(shell go version)"
	@echo "  Project structure:"
	@echo "    day_01/terminal-chat/ - Terminal chat with Emperor Palpatine"
	@echo "    day_02/ - (planned)"
	@echo "    day_03/ - (planned)"
	@echo "    day_04/ - (planned)"
	@echo "    day_05/ - (planned)"
	@echo "    day_06/ - (planned)"