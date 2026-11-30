#!/usr/bin/env bash
set -euo pipefail
mkdir -p assets/models
dest="assets/models/selfie_segmenter.tflite"
url="https://storage.googleapis.com/mediapipe-models/image_segmenter/selfie_segmenter/float16/1/selfie_segmenter.tflite"
digest="191ac9529ae506ee0beefa6b2c945a172dab9d07d1e802a290a4e4038226658b"
valid() {
  [[ -f "$1" ]] && printf '%s  %s\n' "$digest" "$1" | sha256sum --check --status
}
if valid "$dest"; then
  echo "Verified offline segmentation model."
  exit 0
fi
tmp=$(mktemp "$dest.XXXXXXXX")
trap 'rm -f "$tmp"' EXIT
curl --fail --location --retry 3 --connect-timeout 20 --max-time 120 "$url" -o "$tmp"
valid "$tmp" || { echo "Segmentation model checksum mismatch" >&2; exit 1; }
mv "$tmp" "$dest"
echo "Bundled verified offline segmentation model."
