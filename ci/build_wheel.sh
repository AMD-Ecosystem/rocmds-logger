#!/bin/bash
# Copyright (c) 2025, NVIDIA CORPORATION.

set -euo pipefail

package_name="rapids_logger"
package_dir="python/rapids-logger"
dist_dir="${package_dir}/dist"
final_dir="${RAPIDS_WHEEL_BLD_OUTPUT_DIR}"
# >>>>>>> END NEW CODE (7a678f2)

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

# <<<<<<< OLD CODE from a87d062 (15854bc) - COMMENTED OUT
# RAPIDS_PY_WHEEL_NAME="${package_name}" rapids-upload-wheels-to-s3 cpp "${package_dir}/final_dist"
# =======
# Check that no undefined symbols are present in the shared library
WHEEL_EXPORT_DIR="$(mktemp -d)"
unzip -d "${WHEEL_EXPORT_DIR}" "${final_dir}/*"
LOGGER_LIBRARY=$(find "${WHEEL_EXPORT_DIR}" -type f -name 'librapids_logger.so')
./ci/check_symbols.sh "${LOGGER_LIBRARY}"
# >>>>>>> END NEW CODE (15854bc)
