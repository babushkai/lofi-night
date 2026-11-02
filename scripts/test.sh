#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
python3 scripts/verify-starter-pack.py
swift test --package-path Packages/LofiCore
