#!/usr/bin/env bash
# Regenerate the tagline image on the home page: scripts/make_hero.sh "New tagline"
# Sends only that text to readme-typing-svg and saves the result, so the site has no runtime dependency.
set -euo pipefail
cd "$(dirname "$0")/.."
text=${1:?usage: make_hero.sh \"tagline\"}
curl -sfL -A torito-lab -G "https://readme-typing-svg.demolab.com/" \
    --data-urlencode "lines=$text" -d "font=JetBrains+Mono" -d "size=18" -d "color=888888" \
    -d "center=true" -d "vCenter=true" -d "repeat=false" -d "width=700" -d "height=40" \
    -d "duration=2200" -o docs/assets/hero-tagline.svg
