#!/bin/bash

set -xe

TFSEC_VERSION="latest"
if [ "$INPUT_VERSION" != "latest" ]; then
  TFSEC_VERSION="tags/${INPUT_VERSION}"
fi

wget -O - -q "$(wget -q "https://api.github.com/repos/aquasecurity/tfsec/releases/${TFSEC_VERSION}" -O - | grep -o -E "https://.+?tfsec-linux-amd64" | head -n1)" > tfsec
install tfsec /usr/local/bin/

if [ -n "${GITHUB_WORKSPACE}" ]; then
  cd "${GITHUB_WORKSPACE}" || exit
fi

if [ -n "${INPUT_ADDITIONAL_ARGS}" ]; then
  TFSEC_ARGS_OPTION="${INPUT_ADDITIONAL_ARGS}"
fi

if [ -n "${INPUT_SOFT_FAIL}" ]; then 
  SOFT_FAIL="--soft-fail"
fi

FORMAT=${INPUT_FORMAT:-default}

# Same whitespace split and glob as upstream's unquoted ${TFSEC_ARGS_OPTION};
# nothing in the value is evaluated.
# shellcheck disable=SC2206
tfsec_args=(${TFSEC_ARGS_OPTION})

tfsec --format="${FORMAT}" ${SOFT_FAIL:+"$SOFT_FAIL"} "${tfsec_args[@]}" "${INPUT_WORKING_DIRECTORY}"
