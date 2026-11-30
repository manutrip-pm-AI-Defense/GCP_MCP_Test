# GCP Cloud Functions Deployment

This document covers deploying the MCP server as a GCP Cloud Function (Gen 2).

## Architecture

The GCP Cloud Functions deployment uses:
- **Runtime:** Python 3.11
- **Framework:** `functions-framework` (Google's HTTP function framework)
- **Entry point:** `mcp_handler` in `main.py`
- **Transport:** HTTP with JSON-RPC (MCP streamable-http protocol)

GCP Cloud Functions Gen 2 runs on Cloud Run under the hood, providing:
- Automatic scaling (0 to N instances)
- Up to 60 minutes timeout
- Up to 32 GB memory
- Concurrency support (multiple requests per instance)

## Prerequisites

1. **Google Cloud SDK (gcloud):**
   ```bash
   brew install --cask google-cloud-sdk
   ```

2. **Authenticated and project set:**
   ```bash
   gcloud auth login
   gcloud config set project YOUR_PROJECT_ID
   ```

3. **Required APIs** (enabled automatically by the deploy script):
   - Cloud Functions API
   - Cloud Build API
   - Cloud Run API
   - Artifact Registry API

## Deployment

### Quick Deploy

```bash
# Set your API key (optional)
export NEWSDATA_API_KEY=your_key_here

# Deploy
./deploy_functions.sh
```

### Manual Deploy

```bash
gcloud functions deploy mcp-server \
  --gen2 \
  --region=us-central1 \
  --runtime=python311 \
  --entry-point=mcp_handler \
  --source=. \
  --trigger-http \
  --allow-unauthenticated \
  --memory=512MB \
  --timeout=540s \
  --set-env-vars="NEWSDATA_API_KEY=your_key"
```

### Configuration

Override defaults via environment variables before running `deploy_functions.sh`:

| Variable | Default | Description |
|----------|---------|-------------|
| `GCP_PROJECT` | Current gcloud project | GCP project ID |
| `GCP_REGION` | `us-central1` | Deployment region |
| `FUNCTION_NAME` | `mcp-server` | Cloud Function name |
| `MEMORY` | `512MB` | Memory allocation |
| `TIMEOUT` | `540s` | Function timeout |
| `MIN_INSTANCES` | `0` | Minimum instances (0 = scale to zero) |
| `MAX_INSTANCES` | `10` | Maximum instances |

## Local Testing

Use `functions-framework` to emulate GCP Cloud Functions locally:

```bash
# Install dependencies
pip install -r requirements.txt

# Run locally
functions-framework --target=mcp_handler --debug --port=8080

# Test
curl http://localhost:8080/health
curl -X POST http://localhost:8080 \
  -H "Content-Type: application/json" \
  -d '{"jsonrpc":"2.0","id":1,"method":"initialize"}'
```

## Endpoints

The function handles all HTTP methods on a single URL:

| Method | Path | Description |
|--------|------|-------------|
| GET | `/` | Returns server info JSON |
| GET | `/health` | Health check |
| POST | `/` | MCP JSON-RPC handler |
| DELETE | `/` | Session cleanup (returns 200) |
| OPTIONS | `/` | CORS preflight |

## Monitoring

```bash
# View logs
gcloud functions logs read mcp-server --gen2 --region=us-central1

# Stream logs
gcloud functions logs read mcp-server --gen2 --region=us-central1 --limit=50

# View in Cloud Console
# https://console.cloud.google.com/functions/details/us-central1/mcp-server
```

## Cleanup

```bash
gcloud functions delete mcp-server --gen2 --region=us-central1 --quiet
```

## Differences from Azure Functions

| Aspect | Azure Functions | GCP Cloud Functions |
|--------|----------------|-------------------|
| Config file | `host.json` | None needed |
| Entry point | `function_app.py` with `@app.route()` | `main.py` with `@functions_framework.http` |
| SDK | `azure-functions` | `functions-framework` |
| Request object | `func.HttpRequest` | `flask.Request` |
| Response object | `func.HttpResponse` | `flask.Response` |
| Deployment | `func azure functionapp publish` | `gcloud functions deploy` |
| Ignore file | `.funcignore` | `.gcloudignore` |
| Local testing | `func start` | `functions-framework --target=...` |
