#!/usr/bin/env bash
#
# Build IntelMausi.kext with native Xcode + MacKernelSDK.
#
# Produces an Intel x86_64 kext (compatible with X99 / LGA2011-3 and other
# 64-bit Intel Macs) targeting macOS 10.13 High Sierra through macOS 15 Sequoia
# and newer.
#
# Usage:
#   ./scripts/build-xcode.sh [Debug|Release]   (default: Release)

set -euo pipefail

CONFIG="${1:-Release}"
if [[ "$CONFIG" != "Debug" && "$CONFIG" != "Release" ]]; then
  echo "error: configuration must be 'Debug' or 'Release' (got '$CONFIG')" >&2
  exit 1
fi

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

if [[ "$(uname -s)" != "Darwin" ]]; then
  echo "error: native Xcode builds require macOS." >&2
  exit 1
fi

if ! command -v xcodebuild >/dev/null 2>&1; then
  echo "error: xcodebuild not found. Install Xcode from the App Store / Apple Developer," >&2
  echo "       open it once to accept the license, then run: sudo xcodebuild -license accept" >&2
  exit 1
fi

# Ensure MacKernelSDK is present inside the project directory.
if [[ ! -f MacKernelSDK/Library/x86_64/libkmod.a ]]; then
  echo "==> Fetching acidanthera/MacKernelSDK into ./MacKernelSDK"
  if [[ -d MacKernelSDK/.git ]]; then
    git -C MacKernelSDK fetch --depth 1 origin master
    git -C MacKernelSDK checkout FETCH_HEAD
  else
    rm -rf MacKernelSDK
    git clone --depth 1 https://github.com/acidanthera/MacKernelSDK.git MacKernelSDK
  fi
fi

echo "==> Using $(xcodebuild -version | tr '\n' ' ')"
echo "==> Building IntelMausi ($CONFIG, x86_64)"

# SYMROOT/OBJROOT pin the products to ./build, matching the paths the summary
# below and the CI artifact globs (build/*/*.zip) expect. Without them a
# -scheme build silently goes to ~/Library/Developer/Xcode/DerivedData.
#
# Wipe ./build up front instead of passing "clean": the new build system
# refuses to delete a SYMROOT that contains files it did not create itself.
rm -rf "$ROOT/build"

xcodebuild \
  -project IntelMausiEthernet.xcodeproj \
  -scheme IntelMausi \
  -configuration "$CONFIG" \
  ARCHS=x86_64 \
  ONLY_ACTIVE_ARCH=NO \
  "SYMROOT=$ROOT/build" \
  "OBJROOT=$ROOT/build/Intermediates" \
  build

ZIP="$(find "$ROOT/build/$CONFIG" -maxdepth 1 -iname 'IntelMausi-*-'"$CONFIG"'.zip' -print -quit)"
echo
echo "Build succeeded: ${ZIP:-$ROOT/build/$CONFIG/IntelMausi.kext}"
if [[ -n "${ZIP:-}" ]] && command -v shasum >/dev/null 2>&1; then
  shasum -a 256 "$ZIP"
fi
