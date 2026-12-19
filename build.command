#!/usr/bin/env bash
# Double-clickable Finder wrapper for building IntelMausi.kext with Xcode.
cd "$(dirname "$0")"
if ./scripts/build-xcode.sh Release; then
  echo
  echo "Done. Press any key to close this window."
else
  echo
  echo "Build failed. See the messages above."
fi
read -r -n 1 -s || true
