#!/usr/bin/env sh
# Usage: ./verify/markdown-links-live.sh <markdown-file>
# Verifies that Markdown deliverables only contain public HTTP(S) links
# and that each link returns a 2xx or 3xx response. Uses live network checks.

set -eu

if [ "$#" -ne 1 ]; then
  echo "Usage: ./verify/markdown-links-live.sh <markdown-file>" >&2
  exit 2
fi

file=$1

if [ ! -f "$file" ]; then
  echo "FAIL: file not found: $file" >&2
  exit 1
fi

if ! command -v curl >/dev/null 2>&1; then
  echo "FAIL: curl is required" >&2
  exit 1
fi

urls=$(
  grep -Eo 'https?://[^[:space:]<>)"]+' "$file" |
    sed 's/[.,;:!?]*$//' |
    sort -u || true
)

if [ -z "$urls" ]; then
  echo "FAIL: no HTTP(S) links found in $file" >&2
  exit 1
fi

failures=0
checked=0

is_private_host() {
  host=$1

  case "$host" in
    localhost|localhost.*|*.localhost|*.local|0.*|10.*|127.*|169.254.*|192.168.*)
      return 0
      ;;
  esac

  case "$host" in
    172.*)
      second=$(printf '%s\n' "$host" | cut -d. -f2)
      if [ "$second" -ge 16 ] 2>/dev/null && [ "$second" -le 31 ] 2>/dev/null; then
        return 0
      fi
      ;;
  esac

  return 1
}

for url in $urls; do
  checked=$((checked + 1))
  host=$(printf '%s\n' "$url" | sed -E 's#^[Hh][Tt][Tt][Pp][Ss]?://([^/:?#]+).*#\1#' | tr 'A-Z' 'a-z')

  if is_private_host "$host"; then
    echo "FAIL: private or local host is not allowed: $url" >&2
    failures=$((failures + 1))
    continue
  fi

  status=$(curl -sS -L -o /dev/null -w '%{http_code}' --max-time 15 --proto '=http,https' "$url" || true)

  case "$status" in
    2*|3*)
      echo "OK: $status $url"
      ;;
    *)
      echo "FAIL: $status $url" >&2
      failures=$((failures + 1))
      ;;
  esac
done

if [ "$failures" -ne 0 ]; then
  echo "FAIL: $failures of $checked link(s) failed" >&2
  exit 1
fi

echo "PASS: checked $checked public link(s)"
