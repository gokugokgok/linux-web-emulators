#!/usr/bin/env bash
# Build script for all emulators
# Run this locally, then commit the generated files
# For Cloudflare Pages, the output should be in the root directory

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
echo "Building from: $ROOT_DIR"

# Colors
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

log() { echo -e "${GREEN}[BUILD]${NC} $*"; }
warn() { echo -e "${YELLOW}[WARN]${NC} $*"; }
error() { echo -e "${RED}[ERROR]${NC} $*"; }

# ============================================================
# JSLinux - Pure JS, just copy files
# ============================================================
build_jslinux() {
  log "Setting up JSLinux (no build needed)..."
  mkdir -p "$ROOT_DIR/jslinux"
  cp -r "$ROOT_DIR/jslinux-src/"* "$ROOT_DIR/jslinux/" 2>/dev/null || true
  # The submodule is already at jslinux/, just ensure it's accessible
  log "JSLinux ready at /jslinux/"
}

# ============================================================
# v86 - Requires Rust + wasm32 target
# ============================================================
build_v86() {
  log "Building v86..."
  if ! command -v cargo &> /dev/null; then
    error "Rust not installed. Install from https://rustup.rs/"
    error "Then run: rustup target add wasm32-unknown-unknown"
    return 1
  fi

  if ! rustup target list --installed | grep -q "wasm32-unknown-unknown"; then
    log "Adding wasm32-unknown-unknown target..."
    rustup target add wasm32-unknown-unknown
  fi

  cd "$ROOT_DIR/v86"

  # Build using Makefile (produces build/ directory)
  log "Running make (this takes several minutes)..."
  make -j"$(nproc)" all

  # Copy build output to deployment location
  mkdir -p "$ROOT_DIR/v86"
  cp -r build/* "$ROOT_DIR/v86/"
  cp index.html "$ROOT_DIR/v86/"
  cp v86.css "$ROOT_DIR/v86/"
  cp -r bios "$ROOT_DIR/v86/"

  log "v86 built and copied to /v86/"
}

# ============================================================
# WebVM - Requires Node.js + npm
# ============================================================
build_webvm() {
  log "Building WebVM..."
  if ! command -v npm &> /dev/null; then
    error "Node.js/npm not installed"
    return 1
  fi

  cd "$ROOT_DIR/webvm"

  log "Installing dependencies..."
  npm ci

  log "Running vite build (static adapter)..."
  npm run build

  # SvelteKit with adapter-static outputs to build/
  mkdir -p "$ROOT_DIR/webvm"
  cp -r build/* "$ROOT_DIR/webvm/"

  log "WebVM built and copied to /webvm/"
}

# ============================================================
# PCjs - Requires Node.js + npm + gulp
# ============================================================
build_pcjs() {
  log "Building PCjs..."
  if ! command -v npm &> /dev/null; then
    error "Node.js/npm not installed"
    return 1
  fi

  cd "$ROOT_DIR/pcjs"

  log "Installing dependencies..."
  npm ci

  log "Running gulp build..."
  npm run build

  # PCjs gulp build outputs to _site/ (Jekyll-style) or similar
  # Check actual output directory
  if [ -d "_site" ]; then
    mkdir -p "$ROOT_DIR/pcjs"
    cp -r _site/* "$ROOT_DIR/pcjs/"
  elif [ -d "dist" ]; then
    mkdir -p "$ROOT_DIR/pcjs"
    cp -r dist/* "$ROOT_DIR/pcjs/"
  else
    warn "PCjs build output directory not found. Check gulpfile.js"
  fi

  log "PCjs built and copied to /pcjs/"
}

# ============================================================
# Main
# ============================================================
main() {
  local targets="${1:-all}"

  case "$targets" in
    all)
      build_jslinux
      build_v86
      build_webvm
      build_pcjs
      ;;
    jslinux) build_jslinux ;;
    v86) build_v86 ;;
    webvm) build_webvm ;;
    pcjs) build_pcjs ;;
    *)
      error "Unknown target: $targets"
      echo "Usage: $0 [all|jslinux|v86|webvm|pcjs]"
      exit 1
      ;;
  esac

  log "Build complete! Deploy the root directory to Cloudflare Pages."
  log "Don't forget to add _headers and _redirects files."
}

main "$@"