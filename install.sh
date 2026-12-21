#!/bin/bash
set -eu
cd "$(dirname "$0")"
test -d HomeBuster.app || ./build.sh
codesign --verify --strict HomeBuster.app
dest="/Applications/HomeBuster.app"
if test -e "$dest" || test -L "$dest"; then echo "An installation already exists at $dest. Move it aside first."; exit 1; fi
ditto HomeBuster.app "$dest"
codesign --verify --deep --strict "$dest"
