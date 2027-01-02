#!/bin/bash
# Prints the CHANGELOG.md section for one version, or fails if there is none.
set -euo pipefail
awk -v v="## $1" '/^## /{on = ($0 == v); next} on {print; if (NF) found = 1} END {exit !found}' "$(dirname "$0")/../CHANGELOG.md"
