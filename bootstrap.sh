#!/usr/bin/env bash
# One-shot bootstrap: fetch this repo on a new machine, then install it.
#
# Clones over HTTPS when git exists (public repo: no credentials needed),
# otherwise downloads the main branch as a tarball. Then runs install.sh.
# Safe to re-run: an existing checkout is reused, never overwritten.
#
#   curl -fsSL https://raw.githubusercontent.com/AFLuo/dsh-skills/main/bootstrap.sh | bash
#   ./bootstrap.sh [--dest DIR] [install.sh options]
set -euo pipefail

DEST="${HOME}/dsh-skills"
ARGS=()

while [ $# -gt 0 ]; do
  case "$1" in
    --dest) DEST="$2"; shift 2 ;;
    --dest=*) DEST="${1#--dest=}"; shift ;;
    *) ARGS+=("$1"); shift ;;
  esac
done

REPO_HTTPS="https://github.com/AFLuo/dsh-skills.git"
TARBALL="https://github.com/AFLuo/dsh-skills/archive/refs/heads/main.tar.gz"

note() { printf '\033[90m    %s\033[0m\n' "$1"; }

if [ -f "$DEST/install.sh" ]; then
  printf '\033[36m==> Reusing existing checkout: %s\033[0m\n' "$DEST"
else
  printf '\033[36m==> Fetching dsh-skills into %s\033[0m\n' "$DEST"
  if command -v git >/dev/null 2>&1; then
    git clone --depth 1 "$REPO_HTTPS" "$DEST" || note "git clone failed; falling back to the tarball"
  else
    note "git not found; using the tarball (no auto-update afterwards)"
  fi

  if [ ! -f "$DEST/install.sh" ]; then
    tmp="$(mktemp -d)"
    curl -fsSL "$TARBALL" -o "$tmp/main.tar.gz"
    tar -xzf "$tmp/main.tar.gz" -C "$tmp"
    [ -f "$tmp/dsh-skills-main/install.sh" ] || { echo "unexpected archive layout" >&2; exit 1; }
    mkdir -p "$(dirname "$DEST")"
    mv "$tmp/dsh-skills-main" "$DEST"
    rm -rf "$tmp"
  fi
fi

exec bash "$DEST/install.sh" ${ARGS[@]+"${ARGS[@]}"}
