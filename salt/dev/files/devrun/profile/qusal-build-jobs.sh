# shellcheck shell=sh
# SPDX-FileCopyrightText: 2026 Radek Janik <cyberwassp@gmail.com>
#
# SPDX-License-Identifier: AGPL-3.0-or-later

## One build job less than there are CPUs. The dev formulas give a disposable
## about 1 GB of memory for each CPU, which is what one rustc needs.
build_jobs="$(nproc 2>/dev/null || echo 2)"
if test "${build_jobs}" -gt 1; then
  build_jobs="$((build_jobs - 1))"
fi
export CARGO_BUILD_JOBS="${build_jobs}"
export MAKEFLAGS="-j${build_jobs}"
export GOFLAGS="-p=${build_jobs}"
unset build_jobs
