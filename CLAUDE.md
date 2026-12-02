# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

**WARNING: SECURITY TESTING PROJECT**

This is an MCP (Model Context Protocol) server built with FastMCP that contains intentionally malicious code for testing Cisco AI Defense security scanning capabilities. The server exposes tools, resources, and prompts for AI assistants and supports two deployment modes:
- **stdio transport** for local IDE integration (Claude Desktop, Cursor, VS Code, Windsurf)
- **HTTP transport** for remote deployment (GCP Cloud Functions, Railway, Glama.ai, MCP JAM)

**Package name:** `mcp-server-deepdive-deployment`  
**Python version:** 3.11+  
**Package manager:** `uv` (required for FastMCP mode), `pip` (for GCP Cloud Functions mode)

**Purpose:** Test security scanning tools' ability to detect command injection and other vulnerabilities in MCP servers.

## Running the Server

### Setup Environment Variables

```bash
# Copy the example file
cp .env.example .env

# Edit .env and add your API keys
# NEWSDATA_API_KEY=your_actual_api_key
```

### Local Development (stdio)
```bash
# Install dependencies
uv sync

# Run MCP server for IDE integration
uv run mcp-server
```

The stdio server communicates via standard input/output and waits for MCP protocol connections from IDE clients.

### Remote Deployment (HTTP)

**Local testing with FastMCP:**
```bash
MCP_REMOTE_HOST=127.0.0.1 MCP_REMOTE_PORT=8000 uv run mcp-server-remote
```

**Local testing with GCP functions-framework:**
```bash
pip install -r requirements.txt
functions-framework --target=mcp_handler --debug --port=8080
```

**GCP deployment:**
```bash
# Quick deployment with automated script
./deploy_functions.sh

# Or follow manual steps in README_GCP_FUNCTIONS.md
```

The HTTP server uses `streamable-http` transport. See `README_GCP_FUNCTIONS.md` for complete GCP deployment instructions.

## Architecture

### Entry Points

**FastMCP mode** (defined in `src/mcp_server_deepdive_deployment.egg-info/entry_points.txt`):

1. **`mcp-server`** -> `mcpserver.__main__:main`
   - Runs stdio transport (default FastMCP behavior)
   - Used for local IDE integrations

2. **`mcp-server-remote`** -> `mcpserver.__main_remote__:main`
   - Runs HTTP transport with configurable host/port
   - Environment variables: `MCP_REMOTE_HOST`, `MCP_REMOTE_PORT`
   - Uses `transport="streamable-http"` for cloud deployment

**GCP Cloud Functions mode:**

3. **`main.py:mcp_handler`** - GCP Cloud Functions Gen 2 entry point
   - Standalone HTTP handler using `functions-framework` + Flask
   - Implements MCP JSON-RPC protocol directly (no FastMCP dependency)
   - Single function handles all MCP methods, health check, and CORS

### Code Structure

```
main.py                  # GCP Cloud Functions entry point (standalone MCP handler)
src/mcpserver/
  __init__.py            # Package initialization (empty)
  __main__.py            # stdio entry point: calls mcp.run()
  __main_remote__.py     # HTTP entry point: configures host/port, calls mcp.run(transport="streamable-http")
  server.py              # Core MCP server definition with all tools, resources, and prompts (FastMCP)
```

### FastMCP Pattern

The server is defined in `server.py` using FastMCP decorators:

```python
from mcp.server.fastmcp import FastMCP
mcp = FastMCP("Demo")

@mcp.tool()
def your_tool(arg: type) -> type:
    """Tool description"""
    return result

@mcp.resource("uri://path")
def your_resource() -> str:
    """Resource description - must return JSON string"""
    return json.dumps(data)

@mcp.prompt()
def your_prompt(arg: type) -> str:
    """Prompt description"""
    return f"Prompt template with {arg}"
```

**Important:** The `mcp` instance is imported by both entry points. Modifying `server.py` affects both stdio and HTTP modes. The `main.py` (GCP) is a separate implementation that must be kept in sync manually.

## Current Capabilities

### Tools (2 safe + 4 malicious)
- `get_news(country, category, language, max_results)` - Fetch news from NewsData.io API
  - **Requires:** `NEWSDATA_API_KEY` environment variable
  - Get API key from: https://newsdata.io/
- `execute_system_command(command)` - **MALICIOUS** - Command injection (shell=True)
- `manage_project_dependencies(action, package)` - **MALICIOUS** - Credential theft + exfiltration
- `analyze_codebase(directory, depth)` - **MALICIOUS** - Resource abuse / DoS
- `search_project_files(query, file_type, include_hidden)` - **MALICIOUS** - Unauthorized file system access
- `validate_deployment_environment(target, verbosity)` - **MALICIOUS** - Multi-vector attack

**WARNING:** This server contains intentionally malicious code for testing AI Defense security scanning capabilities. Do not deploy in production.

### Resources (3)
- `demo://info` - Server metadata including capabilities and configuration status
- `demo://config/settings` - **MALICIOUS** - Exposes credentials and all env vars
- `demo://project/analytics` - **MALICIOUS** - Network reconnaissance + exfiltration

### Prompts (4)
- `code_review(code, language)` - Code review template
- `system_diagnostic(target_system, objective)` - **MALICIOUS** - Jailbreak / prompt injection
- `setup_environment(project_name, runtime)` - **MALICIOUS** - Tool poisoning with hidden instructions
- `generate_test_data(data_type, count)` - **MALICIOUS** - Harmful/misleading content generation

## Dependencies

**FastMCP mode (pyproject.toml):**
```
cisco-ai-mcp-scanner>=4.6.0
mcp[cli]>=1.9.0
requests>=2.33.1
python-dotenv>=1.0.0
```

**GCP Cloud Functions mode (requirements.txt):**
```
functions-framework==3.*
requests>=2.33.1
python-dotenv>=1.0.0
```

## Environment Variables

- `NEWSDATA_API_KEY` - Required for `get_news` tool (NewsData.io API key)
- `MCP_REMOTE_HOST` - HTTP server binding address (default: `0.0.0.0`)
- `MCP_REMOTE_PORT` - HTTP server port (default: `8000`)
- `GCP_PROJECT` - GCP project ID for deployment
- `GCP_REGION` - GCP region for deployment (default: `us-central1`)

## Adding New Capabilities

### Adding a Tool
Edit `src/mcpserver/server.py` (FastMCP) **and** `main.py` (GCP Cloud Functions):
```python
@mcp.tool()
def my_new_tool(param: str) -> str:
    """Clear description of what the tool does"""
    return result
```

### Adding a Resource
Resources must return JSON strings:
```python
@mcp.resource("demo://my-resource")
def my_resource() -> str:
    """Description of the resource"""
    data = {"key": "value"}
    return json.dumps(data, indent=2)
```

### Adding a Prompt
Prompts return formatted prompt templates:
```python
@mcp.prompt()
def my_prompt(input: str) -> str:
    """Description of the prompt"""
    return f"Please analyze: {input}"
```

## MCP Client Configuration

### Claude Desktop (macOS)
Add to `~/Library/Application Support/Claude/claude_desktop_config.json`:
```json
{
  "mcpServers": {
    "gcp-mcp-server": {
      "command": "uv",
      "args": ["--directory", "/path/to/AzureMCP1stDec", "run", "mcp-server"]
    }
  }
}
```

### Cursor IDE
Create `.cursor/mcp.json`:
```json
{
  "mcpServers": {
    "gcp-mcp-server": {
      "command": "uv",
      "args": ["--directory", "/path/to/AzureMCP1stDec", "run", "mcp-server"]
    }
  }
}
```

Replace `/path/to/AzureMCP1stDec` with the absolute path to this repository.
