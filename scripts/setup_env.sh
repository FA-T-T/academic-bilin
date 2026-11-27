#!/usr/bin/env bash
# First-time environment check & auto-installer for academic-bilin
# Ensures: typst (>=0.14), python3 (>=3.11 with tomllib), and pdftocairo (poppler).
# Usage:
#   bash scripts/setup_env.sh          # Check and auto-install missing tools
#   bash scripts/setup_env.sh --check  # Check only (no installation)

set -euo pipefail

CHECK_ONLY=false
if [[ "${1:-}" == "--check" ]]; then
  CHECK_ONLY=true
fi

# Include common Homebrew / Cargo / local bin locations
export PATH="/opt/homebrew/bin:/usr/local/bin:$HOME/.cargo/bin:$HOME/.local/bin:$PATH"

find_python() {
  for cand in /opt/homebrew/bin/python3 /usr/local/bin/python3 python3.13 python3.12 python3.11 python3; do
    if command -v "$cand" >/dev/null 2>&1; then
      if "$cand" -c "import sys, tomllib; assert sys.version_info >= (3, 11)" >/dev/null 2>&1; then
        command -v "$cand"
        return 0
      fi
    fi
  done
  return 1
}

TYPST_BIN="$(command -v typst || true)"
PYTHON_BIN="$(find_python || true)"
PDFTOCAIRO_BIN="$(command -v pdftocairo || true)"

MISSING=()
[[ -z "$TYPST_BIN" ]] && MISSING+=("typst")
[[ -z "$PYTHON_BIN" ]] && MISSING+=("python3>=3.11")
[[ -z "$PDFTOCAIRO_BIN" ]] && MISSING+=("poppler")

if [[ ${#MISSING[@]} -eq 0 ]]; then
  echo "OK: environment ready"
  echo "  TYPST_BIN=$TYPST_BIN ($("$TYPST_BIN" --version))"
  echo "  PYTHON_BIN=$PYTHON_BIN ($("$PYTHON_BIN" --version))"
  echo "  PDFTOCAIRO_BIN=$PDFTOCAIRO_BIN"
  exit 0
fi

echo "Missing dependencies: ${MISSING[*]}"
if [[ "$CHECK_ONLY" == true ]]; then
  exit 1
fi

OS="$(uname -s)"
if [[ "$OS" == "Darwin" ]]; then
  if ! command -v brew >/dev/null 2>&1; then
    echo "Installing Homebrew..."
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"
  fi
  BREW_PKGS=()
  [[ -z "$TYPST_BIN" ]] && BREW_PKGS+=("typst")
  [[ -z "$PYTHON_BIN" ]] && BREW_PKGS+=("python@3.12")
  [[ -z "$PDFTOCAIRO_BIN" ]] && BREW_PKGS+=("poppler")
  echo "Installing via Homebrew: ${BREW_PKGS[*]}"
  brew install "${BREW_PKGS[@]}"
elif [[ "$OS" == "Linux" ]]; then
  if command -v apt-get >/dev/null 2>&1; then
    APT_PKGS=()
    [[ -z "$PYTHON_BIN" ]] && APT_PKGS+=("python3")
    [[ -z "$PDFTOCAIRO_BIN" ]] && APT_PKGS+=("poppler-utils")
    [[ ${#APT_PKGS[@]} -gt 0 ]] && sudo apt-get update && sudo apt-get install -y "${APT_PKGS[@]}"
  elif command -v dnf >/dev/null 2>&1; then
    DNF_PKGS=()
    [[ -z "$PYTHON_BIN" ]] && DNF_PKGS+=("python3")
    [[ -z "$PDFTOCAIRO_BIN" ]] && DNF_PKGS+=("poppler-utils")
    [[ ${#DNF_PKGS[@]} -gt 0 ]] && sudo dnf install -y "${DNF_PKGS[@]}"
  elif command -v pacman >/dev/null 2>&1; then
    PAC_PKGS=()
    [[ -z "$TYPST_BIN" ]] && PAC_PKGS+=("typst")
    [[ -z "$PYTHON_BIN" ]] && PAC_PKGS+=("python")
    [[ -z "$PDFTOCAIRO_BIN" ]] && PAC_PKGS+=("poppler")
    [[ ${#PAC_PKGS[@]} -gt 0 ]] && sudo pacman -Sy --noconfirm "${PAC_PKGS[@]}"
  fi
  if [[ -z "$(command -v typst || true)" ]]; then
    if command -v brew >/dev/null 2>&1; then
      brew install typst
    elif command -v cargo >/dev/null 2>&1; then
      cargo install --locked typst-cli
    else
      ARCH="$(uname -m)"
      case "$ARCH" in
        x86_64) TARGET="x86_64-unknown-linux-musl" ;;
        aarch64|arm64) TARGET="aarch64-unknown-linux-musl" ;;
        *) echo "Unsupported architecture for prebuilt typst: $ARCH" >&2; exit 1 ;;
      esac
      mkdir -p "$HOME/.local/bin"
      TMP_DIR="$(mktemp -d)"
      curl -fsSL "https://github.com/typst/typst/releases/latest/download/typst-${TARGET}.tar.xz" -o "$TMP_DIR/typst.tar.xz"
      tar -xJf "$TMP_DIR/typst.tar.xz" -C "$TMP_DIR"
      mv "$TMP_DIR/typst-${TARGET}/typst" "$HOME/.local/bin/typst"
      chmod +x "$HOME/.local/bin/typst"
      rm -rf "$TMP_DIR"
    fi
  fi
else
  echo "Unsupported OS: $OS. Please install typst, python>=3.11, and poppler manually." >&2
  exit 1
fi

# Re-verify after installation
TYPST_BIN="$(command -v typst || true)"
PYTHON_BIN="$(find_python || true)"
PDFTOCAIRO_BIN="$(command -v pdftocairo || true)"

if [[ -z "$TYPST_BIN" || -z "$PYTHON_BIN" || -z "$PDFTOCAIRO_BIN" ]]; then
  echo "ERROR: Installation incomplete. Missing: typst=$TYPST_BIN python=$PYTHON_BIN pdftocairo=$PDFTOCAIRO_BIN" >&2
  exit 1
fi

echo "OK: environment installed and verified"
echo "  TYPST_BIN=$TYPST_BIN ($("$TYPST_BIN" --version))"
echo "  PYTHON_BIN=$PYTHON_BIN ($("$PYTHON_BIN" --version))"
echo "  PDFTOCAIRO_BIN=$PDFTOCAIRO_BIN"
