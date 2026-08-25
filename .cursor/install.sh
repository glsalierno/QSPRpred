#!/usr/bin/env bash
#
# Idempotent development-environment setup for QSPRpred (Cloud Agent `install`).
#
# Creates a local virtualenv at ./.venv and installs QSPRpred in editable mode
# together with its optional "extra" (extended descriptor sets) and "deep"
# (PyTorch models) feature sets, plus the developer tooling the project uses
# (ruff, yapf, isort, pre-commit, pytest) and Jupyter for the tutorials.
#
# A constraints file (.cursor/constraints.txt) pins a coherent, wheel-available
# dependency stack; see that file for the rationale.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_ROOT"

VENV="$REPO_ROOT/.venv"
PY="${PYTHON:-python3}"

# Create the virtualenv. On a bare Debian/Ubuntu base image the stdlib `venv`
# module cannot bootstrap pip because it is split into the `python3-venv`
# system package; install it on demand so setup works on any base image.
if [ ! -x "$VENV/bin/python" ]; then
  if ! "$PY" -m venv "$VENV" 2>/dev/null; then
    echo "python3 venv unavailable; installing python3-venv..."
    sudo apt-get update -qq
    sudo apt-get install -y python3-venv
    rm -rf "$VENV"
    "$PY" -m venv "$VENV"
  fi
fi

"$VENV/bin/pip" install --upgrade pip wheel setuptools

# Install CPU-only PyTorch first so the heavy multi-GB CUDA wheels are never
# pulled onto the CPU-only Cloud Agent VM. This satisfies the "deep" extra's
# `torch` requirement, so the editable install below reuses it as-is.
"$VENV/bin/pip" install --index-url https://download.pytorch.org/whl/cpu torch

# Editable install of QSPRpred with extended descriptors + deep-learning models
# and developer tooling, constrained to a coherent Python 3.12 stack.
"$VENV/bin/pip" install -e ".[extra,deep]" \
  -c "$REPO_ROOT/.cursor/constraints.txt" \
  pre-commit isort yapf ruff pytest jupyterlab nbconvert

echo "QSPRpred development environment ready."
"$VENV/bin/python" -c "import qsprpred; print('QSPRpred', qsprpred.__version__)"
