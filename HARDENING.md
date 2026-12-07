<!-- markdownlint-disable -->

# Hardening Report: aquasecurity--tfsec-action/v1.0.2

> This file was generated automatically by the hardening agent.

**Policy SHA:** `374911c4be584df24e6da57af2d990570ef0f859`

**Test Policy SHA:** `843adf9e4b8f85d0c08b27b9d0b09dd094b54702`

**Harden Agent Version:** `2`

Action **aquasecurity--tfsec-action/v1.0.2** was hardened automatically. 2 finding(s) were identified and resolved across 1 iteration(s).

## Findings Fixed

### script-injection (severity: high)

Carried forward from this version's previous harden, which fixed it; fix it again unless the code no longer has the problem. Sub-rule (b) violation: entrypoint.sh uses unquoted shell variable expansions of workflow-controllable input values in shell commands.

1. Line 27: `tfsec --format=${FORMAT} ${SOFT_FAIL} ${TFSEC_ARGS_OPTION} "${INPUT_WORKING_DIRECTORY}"` — `${FORMAT}` (sourced from `INPUT_FORMAT`/`inputs.format`), `${SOFT_FAIL}` (sourced from `INPUT_SOFT_FAIL`/`inputs.soft_fail`), and `${TFSEC_ARGS_OPTION}` (sourced from `INPUT_ADDITIONAL_ARGS`/`inputs.additional_args`) are all unquoted. An attacker-controlled value containing shell metacharacters (`;`, `|`, `&`, `$(...)`, etc.) will be parsed by the shell, enabling command injection.

2. Line 10: `wget -q https://api.github.com/repos/aquasecurity/tfsec/releases/${TFSEC_VERSION} -O -` — `${TFSEC_VERSION}` is derived from `INPUT_VERSION` (`inputs.version`) and is unquoted inside the URL, allowing shell metacharacter injection.

All of these variables should be double-quoted: `"${FORMAT}"`, `"${SOFT_FAIL}"`, `"${TFSEC_ARGS_OPTION}"`, `"${TFSEC_VERSION}"`.

Locations:

- `entrypoint.sh:10`
- `entrypoint.sh:27`

### prior-fix (severity: high)

Carried forward from this version's previous harden, which fixed it; fix it again unless the code no longer has the problem. The previous harden changed entrypoint.sh without recording a finding for it, and this analysis reported nothing there. Re-apply its security changes unless the code no longer needs them. The previous patch:
```diff
diff --git a/entrypoint.sh b/entrypoint.sh
index 18149f6..99bd2d2 100755
--- a/entrypoint.sh
+++ b/entrypoint.sh
@@ -7,7 +7,7 @@ if [ "$INPUT_VERSION" != "latest" ]; then
   TFSEC_VERSION="tags/${INPUT_VERSION}"
 fi
 
-wget -O - -q "$(wget -q https://api.github.com/repos/aquasecurity/tfsec/releases/${TFSEC_VERSION} -O - | grep -o -E "https://.+?tfsec-linux-amd64" | head -n1)" > tfsec
+wget -O - -q "$(wget -q "https://api.github.com/repos/aquasecurity/tfsec/releases/${TFSEC_VERSION}" -O - | grep -o -E "https://.+?tfsec-linux-amd64" | head -n1)" > tfsec
 install tfsec /usr/local/bin/
 
 if [ -n "${GITHUB_WORKSPACE}" ]; then
@@ -24,4 +24,10 @@ fi
 
 FORMAT=${INPUT_FORMAT:-default}
 
-tfsec  --format=${FORMAT} ${SOFT_FAIL} ${TFSEC_ARGS_OPTION} "${INPUT_WORKING_DIRECTORY}" 
+tfsec_args=()
+if [ -n "${TFSEC_ARGS_OPTION}" ]; then
+  while IFS= read -r -d '' t; do tfsec_args+=("$t"); done \
+    < <(printf '%s' "${TFSEC_ARGS_OPTION}" | xargs printf '%s\0')
+fi
+
+tfsec --format="${FORMAT}" ${SOFT_FAIL:+"$SOFT_FAIL"} "${tfsec_args[@]}" "${INPUT_WORKING_DIRECTORY}"

```

Locations:

- `entrypoint.sh`

## Iteration Notes

### Iteration 1

**Fixes applied:** script-injection, prior-fix

**Notes:**

I fixed both findings in entrypoint.sh. The release API URL is now double-quoted, and so are ${TFSEC_VERSION} and --format="${FORMAT}". SOFT_FAIL is passed as ${SOFT_FAIL:+"$SOFT_FAIL"}, so it is dropped when empty. additional_args is a list of flags, and upstream expanded it unquoted from an environment variable. I kept that behaviour by assigning it unquoted to a bash array (tfsec_args=(${TFSEC_ARGS_OPTION})) and passing "${tfsec_args[@]}". It splits on whitespace and expands globs exactly as upstream did, and nothing in the value gets run as code. I did not reuse the previous harden's xargs split: it treats quotes differently from upstream, an apostrophe in the value would drop the arguments after it, and it ran an external printf. The array syntax works because the Dockerfile already installs bash (alpine image, apk add bash). I made no changes to action.yml or the Dockerfile, and nothing was run or tested.

