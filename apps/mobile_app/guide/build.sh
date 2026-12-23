#!/bin/sh
# Rebuilds every guide from the JSON in this folder: markdown, html and the
# *_guide.dart the app reads. Run it from anywhere; output lands in ./build and
# the dart is copied into ../lib.
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
for s in render.py beams_render.py columns_render.py columns_screen.py footings_emit.py footings_screen.py slabs_render.py; do
  python3 "$HERE/$s"
done
cp "$HERE"/build/*_guide.dart "$HERE/../lib/"

python3 "$HERE/check.py" || exit 1
python3 "$HERE/bidi_guard.py" || exit 1
