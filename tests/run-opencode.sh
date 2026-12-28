#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

mkdir -p "$tmp/bin" "$tmp/work"
cat > "$tmp/bin/opencode" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$@" >> "${FAKE_OPENCODE_ARGS:-/dev/null}"
sleep "${FAKE_OPENCODE_SLEEP:-0}"
if [ -n "${FAKE_OPENCODE_OUT_FILE:-}" ] && [ -f "$FAKE_OPENCODE_OUT_FILE" ]; then
  cat "$FAKE_OPENCODE_OUT_FILE"
else
  printf 'REPLACEMENT_A\nREPLACEMENT_B\n'
fi
EOF
chmod +x "$tmp/bin/opencode"

PATH="$tmp/bin:$PATH" \
FAKE_OPENCODE_ARGS="$tmp/args.log" \
FAKE_OPENCODE_SLEEP="0.25" \
FAKE_OPENCODE_WORK="$tmp/work" \
NVIM_CONFIG_ROOT="$root" \
timeout 30s "${NVIM:-nvim}" --headless -u NONE -c "luafile $root/tests/opencode_test.lua"
