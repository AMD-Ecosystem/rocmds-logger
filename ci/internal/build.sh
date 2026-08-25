#!/usr/bin/env bash
# MIT License
#
# Copyright (c) 2026 Advanced Micro Devices, Inc.
#
# Permission is hereby granted, free of charge, to any person obtaining a copy
# of this software and associated documentation files (the "Software"), to deal
# in the Software without restriction, including without limitation the rights
# to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
# copies of the Software, and to permit persons to whom the Software is
# furnished to do so, subject to the following conditions:
#
# The above copyright notice and this permission notice shall be included in all
# copies or substantial portions of the Software.
#
# THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
# IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
# FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
# AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
# LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
# OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
# SOFTWARE.

# Build ROCmDS-Logger: the C++ library, its DEB/RPM packages and the Python
# wheel. Packages and the wheel are written to BUILD_ARTIFACTS_DIR.
#
# Required environment variables:
#   SRC_DIR              Parent directory of the project checkout.
#   BUILD_DIR            Scratch directory for the build tree.
#   INSTALL_DIR          Prefix the packages are built for.
#   BUILD_ARTIFACTS_DIR  Destination for the generated packages and wheel.
#
# Optional environment variables:
#   PROJECT_ID                      Checkout directory name under SRC_DIR
#                                   (default: rocmds_logger).
#   CMAKE_INSTALL_PREFIX            Install prefix, overriding INSTALL_DIR.
#   CPACK_PACKAGING_INSTALL_PREFIX  Prefix baked into the packages. Defaults to
#                                   the install prefix.
#   ROCMDS_LOGGER_CPACK_GENERATORS  Semicolon separated CPack generator list.
#                                   Defaults to the generators whose backend is
#                                   present (RPM and/or DEB).
#   ROCMDS_LOGGER_BUILD_TESTS       Configure the C++ tests (default: OFF).
#   ROCMDS_LOGGER_AUDITWHEEL        Run auditwheel repair on the wheel. Defaults
#                                   to true inside manylinux images (where
#                                   AUDITWHEEL_PLAT is set), false otherwise.
#   RAPIDS_CMAKE_MODULE_PATH        Local rapids-cmake modules; avoids the
#                                   download performed by rapids_config.cmake.
#   CC / CXX / CMAKE_GENERATOR      Honoured as-is; Ninja is selected
#                                   automatically when no generator is given.
#   CMAKE_VERSION                   Version of the cmake package to install into
#                                   the venv under BUILD_DIR that supplies
#                                   cmake, cpack and ctest. Unset means whatever
#                                   cmake is on PATH.
#   CMAKE_BUILD_PARALLEL_LEVEL, MAX_JOBS   Build parallelism.

set -xeu

: "${SRC_DIR:?SRC_DIR must be set}"
: "${BUILD_DIR:?BUILD_DIR must be set}"
: "${INSTALL_DIR:?INSTALL_DIR must be set}"
: "${BUILD_ARTIFACTS_DIR:?BUILD_ARTIFACTS_DIR must be set}"

PROJECT_ID="${PROJECT_ID:-rocmds_logger}"
install_prefix="${CMAKE_INSTALL_PREFIX:-${INSTALL_DIR}}"
package_prefix="${CPACK_PACKAGING_INSTALL_PREFIX:-${install_prefix}}"

src_dir="${SRC_DIR}/${PROJECT_ID}"
build_src_dir="${BUILD_DIR}/${PROJECT_ID}"
build_build_dir="${build_src_dir}/build"

if [ ! -d "${src_dir}" ]; then
    echo "ERROR: source tree not found: ${src_dir}" >&2
    exit 2
fi

mkdir -p "${BUILD_ARTIFACTS_DIR}"

# The Python package reaches its version file through a symlink into the
# repository root, so the whole tree is copied to keep the checkout pristine.
rm -rf "${build_src_dir}"
mkdir -p "${BUILD_DIR}"
cp -R "${src_dir}" "${build_src_dir}"

#### packaging backends

if [ -n "${ROCMDS_LOGGER_CPACK_GENERATORS:-}" ]; then
    cpack_generators="${ROCMDS_LOGGER_CPACK_GENERATORS}"
else
    detected=()
    if command -v rpmbuild >/dev/null 2>&1; then
        detected+=("RPM")
    fi
    if command -v dpkg-deb >/dev/null 2>&1; then
        detected+=("DEB")
    fi
    cpack_generators="$(IFS=';'; echo "${detected[*]:-}")"
fi

if [ -z "${cpack_generators}" ]; then
    echo "ERROR: no CPack backend available (need rpmbuild and/or dpkg-deb);" \
         "run ci/internal/prepare.sh first" >&2
    exit 2
fi

#### C++ library and packages

# cmake, cpack and ctest come from this venv.
# The wheel step below has its own venv and gets cmake from pip build isolation.
if [ -n "${CMAKE_VERSION:-}" ]; then
    python3 --version
    python3 -m venv "${build_src_dir}/_cmake_venv"
    # shellcheck disable=SC1091
    . "${build_src_dir}/_cmake_venv/bin/activate"
    python3 -m pip install --upgrade pip
    python3 -m pip install "cmake==${CMAKE_VERSION}"
fi
cmake --version && cpack --version && ctest --version

cmake_args=(
    -DCMAKE_VERBOSE_MAKEFILE=ON
    -DBUILD_TESTS="${ROCMDS_LOGGER_BUILD_TESTS:-OFF}"
    -DCMAKE_INSTALL_PREFIX="${install_prefix}"
    -DCPACK_PACKAGING_INSTALL_PREFIX="${package_prefix}"
    -DCPACK_OUTPUT_FILE_PREFIX="${BUILD_ARTIFACTS_DIR}"
)

if [ -z "${CMAKE_GENERATOR:-}" ]; then
    if command -v ninja >/dev/null 2>&1; then
        export CMAKE_GENERATOR="Ninja"
    elif command -v ninja-build >/dev/null 2>&1; then
        export CMAKE_GENERATOR="Ninja"
        cmake_args+=(-DCMAKE_MAKE_PROGRAM="$(command -v ninja-build)")
    fi
fi

cmake -S "${build_src_dir}" -B "${build_build_dir}" "${cmake_args[@]}"
cmake --build "${build_build_dir}" \
    --parallel "${CMAKE_BUILD_PARALLEL_LEVEL:-${MAX_JOBS:-1}}"

( cd "${build_build_dir}" && cpack -G "${cpack_generators}" )

#### Python wheel

if [ -n "${ROCMDS_LOGGER_AUDITWHEEL:-}" ]; then
    run_auditwheel="${ROCMDS_LOGGER_AUDITWHEEL}"
elif [ -n "${AUDITWHEEL_PLAT:-}" ]; then
    run_auditwheel="true"
else
    run_auditwheel="false"
fi

venv_dir="${build_src_dir}/_venv"
dist_dir="${build_src_dir}/_dist"

rm -rf "${venv_dir}" "${dist_dir}"
mkdir -p "${dist_dir}"

python3 -m venv "${venv_dir}"
# shellcheck disable=SC1091
. "${venv_dir}/bin/activate"

python3 -m pip install --upgrade pip
python3 -m pip install wheel
if [ "${run_auditwheel}" == "true" ]; then
    python3 -m pip install auditwheel patchelf
fi

python3 -m pip wheel "${build_src_dir}/python/rapids-logger" \
    -w "${dist_dir}" \
    -v \
    --no-deps \
    --disable-pip-version-check

if [ "${run_auditwheel}" == "true" ]; then
    # --exclude "*": tag the wheel for manylinux without vendoring any
    # external shared libraries into it.
    python3 -m auditwheel repair \
        --exclude "*" \
        -w "${BUILD_ARTIFACTS_DIR}" \
        "${dist_dir}"/*.whl
else
    cp -v "${dist_dir}"/*.whl "${BUILD_ARTIFACTS_DIR}/"
fi

deactivate
rm -rf "${venv_dir}"

ls -l "${BUILD_ARTIFACTS_DIR}"
