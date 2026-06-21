#!/usr/bin/env bash
# CodeGraph session-end hook — final re-index and diagnostics
CODEGRAPH_BIN="${CODEGRAPH_BIN:-/home/ga111o/.local/bin/codegraph}"
"$CODEGRAPH_BIN" hook-session-end 2>/dev/null || echo '{"continue":true}'
