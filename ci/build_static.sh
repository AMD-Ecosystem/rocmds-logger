#!/bin/bash
# Copyright (c) 2025, NVIDIA CORPORATION.
# Modifications Copyright (c) 2026 Advanced Micro Devices, Inc. Permission is hereby granted,
# free of charge, to any person obtaining a copy of this software and associated documentation files
# (the "Software"), to deal in the Software without restriction, including without limitation the
# rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the
# Software, and to permit persons to whom the Software is furnished to do so, subject to the
# following conditions: The above copyright notice and this permission notice shall be included in
# all copies or substantial portions of the Software. THE SOFTWARE IS PROVIDED "AS IS", WITHOUT
# WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF
# MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
# AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN
# ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR
# THE USE OR OTHER DEALINGS IN THE SOFTWARE.

set -euo pipefail

. /opt/conda/etc/profile.d/conda.sh

export CMAKE_GENERATOR=Ninja

rapids-logger "Static cpp build"

ENV_YAML_DIR="$(mktemp -d)"
ENV_FILE="${ENV_YAML_DIR}/env.yaml"
rapids-dependency-file-generator --file-key test_static_library --output conda --matrix "" | tee "${ENV_FILE}"

rapids-mamba-retry env create --yes -f "${ENV_FILE}" -n test

# Temporarily allow unbound variables for conda activation.
set +u
conda activate test
set -u

cmake -S . -B build -DBUILD_SHARED_LIBS=OFF -DBUILD_TESTS=ON
cmake --build build
ctest --test-dir build --output-on-failure
