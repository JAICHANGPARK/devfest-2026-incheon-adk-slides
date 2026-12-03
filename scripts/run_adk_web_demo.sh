#!/usr/bin/env bash
set -euo pipefail

export PATH="$HOME/.pub-cache/bin:$PATH"

DEMO_ROOT="${ADK_DEMO_ROOT:-/tmp/devfest_2026_adk_web_demo}"
AGENT_DIR="$DEMO_ROOT/devfest_incheon_agent"
PORT="${ADK_WEB_PORT:-8000}"
LOCAL_ADK_PKG="${ADK_LOCAL_PKG:-$HOME/Documents/GitHub/adk-labs/adk-dart/adk_dart/packages/adk}"

run_adk() {
  if [[ -f "$LOCAL_ADK_PKG/bin/adk.dart" ]]; then
    (
      cd "$LOCAL_ADK_PKG"
      env -u http_proxy -u https_proxy -u HTTP_PROXY -u HTTPS_PROXY \
        NO_PROXY=127.0.0.1,localhost \
        dart run bin/adk.dart "$@"
    )
  else
    local adk_bin
    adk_bin="$(command -v adk || true)"
    if [[ -z "$adk_bin" && -x "$HOME/.pub-cache/bin/adk" ]]; then
      adk_bin="$HOME/.pub-cache/bin/adk"
    fi
    if [[ -z "$adk_bin" ]]; then
      echo "adk CLI not found. Installing via dart pub global activate adk..."
      dart pub global activate adk
      adk_bin="$HOME/.pub-cache/bin/adk"
    fi
    env -u http_proxy -u https_proxy -u HTTP_PROXY -u HTTPS_PROXY \
      NO_PROXY=127.0.0.1,localhost \
      "$adk_bin" "$@"
  fi
}

mkdir -p "$DEMO_ROOT"

if [[ ! -f "$AGENT_DIR/adk.json" ]]; then
  echo "Creating sample agent at $AGENT_DIR..."
  printf '\n' | run_adk create --app-name devfest_incheon_agent --model gemini-2.5-flash --type CODE "$AGENT_DIR"
  (
    cd "$AGENT_DIR"
    env -u http_proxy -u https_proxy -u HTTP_PROXY -u HTTPS_PROXY \
      NO_PROXY=127.0.0.1,localhost \
      dart pub get --no-precompile >/dev/null 2>&1 || true
  )
fi

EFFECTIVE_API_KEY="${GEMINI_API_KEY:-${GOOGLE_API_KEY:-}}"
if [[ -n "$EFFECTIVE_API_KEY" ]]; then
  printf 'GOOGLE_API_KEY="%s"\nGEMINI_API_KEY="%s"\n' "$EFFECTIVE_API_KEY" "$EFFECTIVE_API_KEY" > "$AGENT_DIR/.env"
  echo "Synced API key from environment into $AGENT_DIR/.env"
elif [[ -f "$AGENT_DIR/.env" ]] && grep -q 'YOUR_API_KEY' "$AGENT_DIR/.env"; then
  echo "Note: Set your real key via 'GEMINI_API_KEY=AIza... ./scripts/run_adk_web_demo.sh' or edit $AGENT_DIR/.env"
fi

echo "Starting adk web on http://127.0.0.1:${PORT}/dev-ui/ (agents_dir: $DEMO_ROOT)"
run_adk web --host 127.0.0.1 --port "$PORT" "$DEMO_ROOT"
