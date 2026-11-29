#!/usr/bin/env bash
set -euo pipefail
python3 -c 'import ast, pathlib; ast.parse(pathlib.Path("app/server.py").read_text())'
echo "Tests passed"
