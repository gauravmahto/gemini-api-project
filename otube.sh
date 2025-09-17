#!/usr/bin/env bash
set -Eeuo pipefail

# otube.sh — Robust HLS downloader for otube/kaltura m3u8 URLs
# - Auto-detects master vs media playlist
# - Uses ffmpeg HLS demuxer (handles AES-128/SAMPLE-AES decryption automatically)
# - Supports passing Referer/User-Agent headers if needed
#
# Usage:
#   ./otube.sh "<m3u8-url>" output.mp4 [--referer https://otube.oracle.com] [--ua "Mozilla/5.0 ..."]
#
# Dependencies: bash, curl, ffmpeg

err() { printf "\033[1;31m[ERR ]\033[0m %s\n" "$*" >&2; }
log() { printf "\033[1;34m[INFO]\033[0m %s\n" "$*"; }

if [[ $# -lt 2 ]]; then
  err "Usage: $0 <m3u8-url> <output.mp4> [--referer URL] [--ua USER_AGENT]"
  exit 1
fi

URL="$1"; shift
OUTPUT="$1"; shift

REFERER=""
UA="Mozilla/5.0"

# Parse optional flags
while [[ $# -gt 0 ]]; do
  case "$1" in
    --referer) REFERER="$2"; shift 2 ;;
    --ua)      UA="$2";      shift 2 ;;
    *) err "Unknown arg: $1"; exit 1 ;;
  esac
done

command -v curl >/dev/null 2>&1 || { err "curl not found"; exit 1; }
command -v ffmpeg >/dev/null 2>&1 || { err "ffmpeg not found"; exit 1; }

WORKDIR="$(mktemp -d -t otube-XXXXXX)"
trap 'rm -rf "$WORKDIR"' EXIT

PL="$WORKDIR/playlist.m3u8"

# Build curl header args
CURL_ARGS=(-sL --fail --retry 3 --retry-delay 1 -A "$UA")
[[ -n "$REFERER" ]] && CURL_ARGS+=(-H "Referer: $REFERER")

log "Fetching playlist..."
if ! curl "${CURL_ARGS[@]}" "$URL" -o "$PL"; then
  err "Failed to fetch playlist (URL may be expired)."
  exit 1
fi

# Detect master vs media
if grep -q '^#EXT-X-STREAM-INF' "$PL"; then
  log "Master playlist detected: selecting highest bandwidth variant..."
  # Pick the last non-comment URL line (often highest bitrate on Kaltura)
  CHILD_REL="$(grep -v '^#' "$PL" | tail -n 1)"
  if [[ -z "$CHILD_REL" ]]; then
    err "Could not locate child playlist in master m3u8."
    exit 1
  fi

  # Resolve child URL (absolute or relative)
  # Use python's urllib to join safely; no placeholders.
  CHILD_URL="$(
    python3 - "$URL" "$CHILD_REL" <<'PY'
import sys
from urllib.parse import urljoin
print(urljoin(sys.argv[1], sys.argv[2]))
PY
  )"

  log "Selected variant: $CHILD_URL"
  URL="$CHILD_URL"

  # Refresh local copy as media playlist
  if ! curl "${CURL_ARGS[@]}" "$URL" -o "$PL"; then
    err "Failed to fetch media playlist."
    exit 1
  fi
else
  log "Media playlist detected."
fi

# Quick diagnostics (useful for debugging)
SEG_COUNT=$(grep -c -E '\.(ts|m4s|mp4)($|\?)' "$PL" || true)
KEY_LINE=$(grep -m1 '^#EXT-X-KEY' "$PL" || true)
[[ -n "$KEY_LINE" ]] && log "Encryption detected: $KEY_LINE"
log "Segments listed: $SEG_COUNT"

# Build ffmpeg header args
FF_HEADERS=()
[[ -n "$REFERER" ]] && FF_HEADERS+=(-headers "Referer: $REFERER\r\n")
FF_HEADERS+=(-user_agent "$UA")

# IMPORTANT: allow crypto/file/http/https/tcp/tls for HLS
# -allowed_extensions ALL needed for some m4s/ts naming
log "Downloading and remuxing via ffmpeg (this also handles decryption)..."
if ! ffmpeg -hide_banner -loglevel error \
    -allowed_extensions ALL \
    -protocol_whitelist "file,http,https,tcp,tls,crypto" \
    "${FF_HEADERS[@]}" \
    -i "$URL" \
    -c copy -movflags +faststart "$OUTPUT"
then
  err "ffmpeg failed. Possible causes:
  - Expired URL token (__hdnea__ time-window elapsed)
  - Network/certificate issue
  - DRM type not supported by ffmpeg"
  exit 1
fi

log "Done → $OUTPUT"
