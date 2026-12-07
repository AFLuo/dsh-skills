#!/usr/bin/env bash
# Install the skills in this repo into the current user's DSH profile.
#
# Symlinks every directory under ./skills into ${DSH_HOME:-$HOME/.dsh}/skills,
# copies ./bin/pdf2txt.py into ${DSH_HOME:-$HOME/.dsh}/bin, and verifies PyMuPDF.
# Idempotent: an existing symlink is replaced, an existing real directory is
# moved aside to <name>.bak-<timestamp> (never deleted).
#
# Usage: ./install.sh [--no-pull]
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DSH_HOME="${DSH_HOME:-$HOME/.dsh}"
SKILL_ROOT="$DSH_HOME/skills"
BIN_ROOT="$DSH_HOME/bin"
STAMP="$(date +%Y%m%d-%H%M%S)"
NO_PULL=0

for arg in "$@"; do
  case "$arg" in
    --no-pull) NO_PULL=1 ;;
    *) echo "unknown option: $arg" >&2; exit 2 ;;
  esac
done

step() { printf '\033[36m==> %s\033[0m\n' "$1"; }
ok()   { printf '\033[32m    %s\033[0m\n' "$1"; }
warn() { printf '\033[33m    %s\033[0m\n' "$1"; }

if [ "$NO_PULL" -eq 0 ] && [ -d "$ROOT/.git" ]; then
  step "Updating repo (git pull --ff-only)"
  if ! git -C "$ROOT" pull --ff-only; then
    warn "git pull failed (offline or diverged); continuing with the local checkout"
  fi
fi

step "Preparing $DSH_HOME"
mkdir -p "$SKILL_ROOT" "$BIN_ROOT"

# Drop links created earlier whose repo directory no longer exists (renamed skill).
for entry in "$SKILL_ROOT"/*; do
  [ -L "$entry" ] || continue
  tgt="$(readlink "$entry" || true)"
  case "$tgt" in
    "$ROOT"/skills/*)
      if [ ! -d "$tgt" ]; then rm "$entry"; ok "removed stale link $(basename "$entry")"; fi
      ;;
  esac
done

for src in "$ROOT"/skills/*/; do
  [ -d "$src" ] || continue
  name="$(basename "$src")"
  target="$SKILL_ROOT/$name"
  if [ -L "$target" ]; then
    rm "$target"
    ok "replaced existing link $name"
  elif [ -e "$target" ]; then
    mv "$target" "$target.bak-$STAMP"
    warn "moved existing directory aside -> $target.bak-$STAMP"
  fi
  ln -s "${src%/}" "$target"
  ok "linked $name -> ${src%/}"
done

if [ -f "$ROOT/bin/pdf2txt.py" ]; then
  cp "$ROOT/bin/pdf2txt.py" "$BIN_ROOT/pdf2txt.py"
  ok "installed pdf2txt.py -> $BIN_ROOT/pdf2txt.py"
fi

step "Checking PyMuPDF"
PY="$(command -v python3 || command -v python || true)"
if [ -z "$PY" ]; then
  warn "python not found on PATH; install Python 3.9+ and PyMuPDF before using the skill"
elif "$PY" -c "import pymupdf" 2>/dev/null; then
  ok "PyMuPDF present ($("$PY" -c 'import pymupdf; print(pymupdf.__version__)'))"
else
  warn "PyMuPDF missing; running: $PY -m pip install --user pymupdf"
  "$PY" -m pip install --disable-pip-version-check --user pymupdf \
    || warn "pip install failed (externally-managed environment?); install pymupdf manually"
fi

printf '\n\033[32mDone. Skills root: %s\033[0m\n' "$SKILL_ROOT"
printf '\033[90mTry:  python "%s/pdf2txt.py" <paper>.pdf --drop-digit-lines\033[0m\n' "$BIN_ROOT"
