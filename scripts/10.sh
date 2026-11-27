#!/bin/bash
set -Eeuo pipefail
cd "$(dirname "$0")/.."
bash teach.sh --auto 10
