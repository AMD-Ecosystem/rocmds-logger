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

package_name="rapids_logger"
package_dir="python/rapids-logger"
dist_dir="${package_dir}/dist"
final_dir="${RAPIDS_WHEEL_BLD_OUTPUT_DIR}"

source rapids-configure-sccache
source rapids-init-pip

rapids-generate-version > ./VERSION

rapids-logger "Building '${package_name}' wheel"
sccache --zero-stats
python -m pip wheel \
    -w "${package_dir}/dist" \
    -v \
    --no-deps \
    --disable-pip-version-check \
    "${package_dir}"
sccache --show-adv-stats

mkdir -p "${package_dir}/final_dist"
python -m auditwheel repair \
    -w "${package_dir}/final_dist" \
    ${package_dir}/dist/*

# Check that no undefined symbols are present in the shared library
WHEEL_EXPORT_DIR="$(mktemp -d)"
unzip -d "${WHEEL_EXPORT_DIR}" "${final_dir}/*"
LOGGER_LIBRARY=$(find "${WHEEL_EXPORT_DIR}" -type f -name 'librapids_logger.so')
./ci/check_symbols.sh "${LOGGER_LIBRARY}"
