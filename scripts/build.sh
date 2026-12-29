#!/bin/sh
# Build web: can velo + v tren PATH
cd "$(dirname "$0")/.." || exit 1
export VFLAGS="-gc none"
velo build webgl "$@"
ls -la build/webgl | head
