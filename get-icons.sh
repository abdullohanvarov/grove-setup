#!/bin/bash
# Fetches the Papirus icons that build.sh packs into the installer.
set -e; cd "$(dirname "$0")"; mkdir -p data/icons; T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
git clone --depth 1 https://github.com/PapirusDevelopmentTeam/papirus-icon-theme "$T/p"
cp -a "$T/p/Papirus" "$T/p/Papirus-Dark" data/icons/
