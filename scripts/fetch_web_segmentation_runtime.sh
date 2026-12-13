#!/usr/bin/env bash
set -euo pipefail

version=1.4.0
digest=90c7f13f997d961821da79409f9bfa4c943641e5786d2142da26970a74adfae1
url="https://registry.npmjs.org/@mediapipe/tasks-vision/-/tasks-vision-${version}.tgz"
staging="$(mktemp -d)"
trap 'rm -rf "$staging"' EXIT
curl --fail --location --retry 3 --connect-timeout 20 --max-time 120 "$url" -o "$staging/tasks-vision.tgz"
printf '%s  %s\n' "$digest" "$staging/tasks-vision.tgz" | sha256sum --check --status
tar -xzf "$staging/tasks-vision.tgz" -C "$staging" --strip-components=1 \
  package/vision_bundle.mjs package/LICENSE package/NOTICE package/wasm
destination=web/segmentation/runtime
mkdir -p "$destination"
cp -R "$staging/vision_bundle.mjs" "$staging/LICENSE" "$staging/NOTICE" "$staging/wasm" "$destination/"
