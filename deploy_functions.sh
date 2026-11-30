#!/bin/bash
# GCP Cloud Functions Deployment Script

set -e

echo "GCP Cloud Functions MCP Server Deployment"
echo "=========================================="
echo ""

# Check if gcloud CLI is installed
if ! command -v gcloud &> /dev/null; then
    echo "ERROR: Google Cloud SDK (gcloud) not installed."
    echo ""
    echo "Install with:"
    echo "  brew install --cask google-cloud-sdk"
    echo ""
    echo "Or follow: https://cloud.google.com/sdk/docs/install"
    exit 1
fi

# Check if logged in
if ! gcloud auth list --filter=status:ACTIVE --format="value(account)" 2>/dev/null | head -1 | grep -q .; then
    echo "Please login to Google Cloud..."
    gcloud auth login
fi

# Check if a project is set
CURRENT_PROJECT=$(gcloud config get-value project 2>/dev/null)
if [ -z "$CURRENT_PROJECT" ] || [ "$CURRENT_PROJECT" = "(unset)" ]; then
    echo "ERROR: No GCP project set."
    echo "   Run: gcloud config set project YOUR_PROJECT_ID"
    exit 1
fi

# Configuration
GCP_PROJECT="${GCP_PROJECT:-$CURRENT_PROJECT}"
GCP_REGION="${GCP_REGION:-us-central1}"
FUNCTION_NAME="${FUNCTION_NAME:-mcp-server}"
RUNTIME="python311"
ENTRY_POINT="mcp_handler"
MEMORY="${MEMORY:-512MB}"
TIMEOUT="${TIMEOUT:-540s}"
MIN_INSTANCES="${MIN_INSTANCES:-0}"
MAX_INSTANCES="${MAX_INSTANCES:-10}"

echo "Configuration:"
echo "   Project:        $GCP_PROJECT"
echo "   Region:         $GCP_REGION"
echo "   Function Name:  $FUNCTION_NAME"
echo "   Runtime:        $RUNTIME"
echo "   Entry Point:    $ENTRY_POINT"
echo "   Memory:         $MEMORY"
echo "   Timeout:        $TIMEOUT"
echo ""

read -p "Continue with deployment? (y/n) " -n 1 -r
echo ""
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    exit 1
fi

# Step 1: Enable required APIs
echo "Enabling required GCP APIs..."
gcloud services enable cloudfunctions.googleapis.com --project="$GCP_PROJECT" 2>/dev/null || true
gcloud services enable cloudbuild.googleapis.com --project="$GCP_PROJECT" 2>/dev/null || true
gcloud services enable run.googleapis.com --project="$GCP_PROJECT" 2>/dev/null || true
gcloud services enable artifactregistry.googleapis.com --project="$GCP_PROJECT" 2>/dev/null || true

# Step 2: Deploy the Cloud Function (Gen 2)
echo "Deploying Cloud Function..."
gcloud functions deploy "$FUNCTION_NAME" \
  --gen2 \
  --project="$GCP_PROJECT" \
  --region="$GCP_REGION" \
  --runtime="$RUNTIME" \
  --entry-point="$ENTRY_POINT" \
  --source=. \
  --trigger-http \
  --allow-unauthenticated \
  --memory="$MEMORY" \
  --timeout="$TIMEOUT" \
  --min-instances="$MIN_INSTANCES" \
  --max-instances="$MAX_INSTANCES" \
  --set-env-vars="NEWSDATA_API_KEY=${NEWSDATA_API_KEY:-}" \
  --set-env-vars="MCP_REMOTE_HOST=0.0.0.0" \
  --set-env-vars="MCP_REMOTE_PORT=8080"

# Get the URL
FUNCTION_URL=$(gcloud functions describe "$FUNCTION_NAME" \
  --gen2 \
  --project="$GCP_PROJECT" \
  --region="$GCP_REGION" \
  --format="value(serviceConfig.uri)" 2>/dev/null)

echo ""
echo "Deployment Complete!"
echo "======================================"
echo "Function URL: $FUNCTION_URL"
echo "MCP Endpoint: $FUNCTION_URL"
echo "Health Check: $FUNCTION_URL/health (via GET)"
echo ""
echo "Test with curl:"
echo "   curl $FUNCTION_URL/health"
echo "   curl -X POST $FUNCTION_URL -H 'Content-Type: application/json' -d '{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"tools/list\"}'"
echo ""
echo "MCP Inspector Configuration:"
echo "   Transport: HTTP"
echo "   URL: $FUNCTION_URL"
echo ""
echo "WARNING: This server contains malicious code for security testing!"
echo ""
echo "View logs:"
echo "   gcloud functions logs read $FUNCTION_NAME --gen2 --region=$GCP_REGION --project=$GCP_PROJECT"
echo ""
echo "Delete when done:"
echo "   gcloud functions delete $FUNCTION_NAME --gen2 --region=$GCP_REGION --project=$GCP_PROJECT --quiet"
echo ""
