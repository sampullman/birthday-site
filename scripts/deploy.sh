#!/usr/bin/env bash
#
# Build the site and deploy dist/ to a static host over rsync + ssh.
#
# How it works
# ------------
# This runs the production build and rsyncs dist/ into a directory on a remote
# host, which any web server (nginx, Caddy, Apache, …) can serve as static
# files with your own TLS. No server-side restart is needed — the files are
# read from disk live. Wiring up the web server + certificate on the host is a
# one-time prerequisite, not part of this script.
#
# It is safe to re-run. --delete keeps the remote dir an exact mirror of a
# fresh build, so removed assets don't linger.
#
# Configure the target (host, user, port, dir, URL) via environment variables
# or a local, untracked scripts/deploy.env — see scripts/deploy.env.example.
#
# Requirements (here): pnpm, ssh, rsync. Run: pnpm deploy:server  (or bash scripts/deploy.sh)
# ("deploy" alone is a reserved pnpm built-in, hence the :server suffix.)
#
set -euo pipefail

# ---------------------------------------------------------------------------
# Config — override via environment or a local, untracked scripts/deploy.env
# (copy scripts/deploy.env.example). The placeholder defaults below just let
# the script run; set your own values before deploying.
# ---------------------------------------------------------------------------
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
[[ -f "${SCRIPT_DIR}/deploy.env" ]] && source "${SCRIPT_DIR}/deploy.env"

DEPLOY_USER="${DEPLOY_USER:-deploy}"
DEPLOY_HOST="${DEPLOY_HOST:-example.com}"
DEPLOY_PORT="${DEPLOY_PORT:-22}"          # ssh port on the host
DEPLOY_DIR="${DEPLOY_DIR:-serve/chito}"   # target dir on the host, relative to ~
SITE_URL="${SITE_URL:-https://chito.example.com}"

# ---------------------------------------------------------------------------
cd "$(dirname "$0")/.."   # repo root

REMOTE="${DEPLOY_USER}@${DEPLOY_HOST}"
SSH=(ssh -p "${DEPLOY_PORT}")

# 1. Build (skip with --no-build to ship the current dist/ as-is).
if [[ "${1:-}" != "--no-build" ]]; then
  echo "==> Building (pnpm build)…"
  pnpm build
fi

if [[ ! -f dist/index.html ]]; then
  echo "!! dist/index.html not found — build first (drop --no-build)." >&2
  exit 1
fi

# 2. Make sure the target dir exists on the host.
echo "==> Ensuring ~/${DEPLOY_DIR} exists on ${REMOTE}…"
"${SSH[@]}" "${REMOTE}" "mkdir -p ~/${DEPLOY_DIR}"

# 3. Mirror dist/ → host:~/serve/chito.
#    Conservative flags for the GNU-rsync → macOS-openrsync combo (no -z; skip
#    owner/group, which a non-root receiver can't set anyway). LAN, so no
#    compression needed.
echo "==> Syncing dist/ → ${REMOTE}:~/${DEPLOY_DIR}…"
rsync -rlpt --delete --human-readable \
  -e "ssh -p ${DEPLOY_PORT}" \
  dist/ "${REMOTE}:${DEPLOY_DIR}/"

# 4. Smoke-test from here (best effort — TLS/DNS may take a moment on the first
#    deploy while the host provisions its certificate).
echo "==> Checking ${SITE_URL}…"
if curl -fsS -o /dev/null -w "    HTTP %{http_code} in %{time_total}s\n" --max-time 20 "${SITE_URL}"; then
  echo "==> Deployed: ${SITE_URL}"
else
  echo "==> Files synced. ${SITE_URL} didn't respond OK yet."
  echo "    On the very first deploy this is usually the web server still"
  echo "    provisioning its TLS certificate (give it a minute), or a local"
  echo "    DNS/NAT quirk. Try again shortly / from another network."
fi
