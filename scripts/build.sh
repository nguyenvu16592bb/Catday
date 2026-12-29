#!/bin/sh
# Build web (cần velo + V 0.5.2 trong PATH)
set -e
cd "$(dirname "$0")/.."
velo build webgl "$@"
ls -la build/webgl | head
