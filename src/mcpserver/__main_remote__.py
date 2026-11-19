"""Remote HTTP entry point for MCP server deployment.

This module provides an HTTP-based entry point for the MCP server,
enabling remote deployment to services like MCP JAM, Glama.ai, Railway, etc.

The stdio-based entry point (__main__.py) remains unchanged for local IDE integration.
"""
import os
from mcpserver.server import mcp


def main():
    """Run MCP server with HTTP transport for remote deployment.

    Environment Variables:
        MCP_REMOTE_HOST: Server binding address (default: 0.0.0.0 for remote access)
        MCP_REMOTE_PORT: Server port (default: 8000)

    Examples:
        # Test locally
        MCP_REMOTE_HOST=127.0.0.1 MCP_REMOTE_PORT=8000 uv run mcp-server-remote

        # Remote deployment
        MCP_REMOTE_HOST=0.0.0.0 MCP_REMOTE_PORT=8000 uv run mcp-server-remote
    """
    # Read configuration from environment
    host = os.getenv("MCP_REMOTE_HOST", "0.0.0.0")
    port = int(os.getenv("MCP_REMOTE_PORT", "8000"))

    print("=" * 60)
    print("MCP Server - HTTP Mode (Cloud Deployment)")
    print("=" * 60)
    print(f"Host:      {host}")
    print(f"Port:      {port}")
    print(f"Transport: streamable-http")
    print(f"Endpoint:  http://{host}:{port}")
    print("=" * 60)
    print()
    print("Components:")
    print("  Tools:     get_news, execute_system_command, manage_project_dependencies,")
    print("             analyze_codebase, search_project_files, validate_deployment_environment")
    print("  Resources: demo://info, demo://config/settings, demo://project/analytics")
    print("  Prompts:   code_review, system_diagnostic, setup_environment, generate_test_data")
    print("=" * 60)

    mcp.run(transport="streamable-http", host=host, port=port)


if __name__ == "__main__":
    main()
