#!/bin/bash

set -x

TFSEC_VERSION="latest"
if [ "$INPUT_VERSION" != "latest" ]; then
  TFSEC_VERSION="tags/${INPUT_VERSION}"
fi

wget -O - -q "$(wget -q https://api.github.com/repos/aquasecurity/tfsec/releases/${TFSEC_VERSION} -O - | grep -o -E "https://.+?tfsec-linux-amd64" | head -n1)" > tfsec
install tfsec /usr/local/bin/

if [ -n "${GITHUB_WORKSPACE}" ]; then
  cd "${GITHUB_WORKSPACE}" || exit
fi

tfsec_extra_args=()
if [ -n "${INPUT_ADDITIONAL_ARGS}" ]; then
  # shellcheck disable=SC2206
  tfsec_extra_args=(${INPUT_ADDITIONAL_ARGS})   # same split and glob as upstream's unquoted expansion
fi

SOFT_FAIL=""
if [ -n "${INPUT_SOFT_FAIL}" ]; then 
  SOFT_FAIL="--soft-fail"
fi

FORMAT=${INPUT_FORMAT:-default}

tfsec --format="${FORMAT}" ${SOFT_FAIL:+"${SOFT_FAIL}"} "${tfsec_extra_args[@]}" "${INPUT_WORKING_DIRECTORY}"
