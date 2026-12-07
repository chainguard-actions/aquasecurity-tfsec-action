<!-- markdownlint-disable -->

# Hardening Report: aquasecurity--tfsec-action/v1.0.3

> This file was generated automatically by the hardening agent.

**Policy SHA:** `374911c4be584df24e6da57af2d990570ef0f859`

**Test Policy SHA:** `843adf9e4b8f85d0c08b27b9d0b09dd094b54702`

**Harden Agent Version:** `2`

Action **aquasecurity--tfsec-action/v1.0.3** was hardened automatically. 2 finding(s) were identified and resolved across 1 iteration(s).

## Findings Fixed

### script-injection (severity: high)

Carried forward from this version's previous harden, which fixed it; fix it again unless the code no longer has the problem. Sub-rule (b): Unquoted shell variable expansion of untrusted data in entrypoint.sh. On line 63, `${TFSEC_ARGS_OPTION}` is expanded without double-quotes. This variable is set directly from `INPUT_ADDITIONAL_ARGS` (a user-controlled action input, line 54: `TFSEC_ARGS_OPTION="${INPUT_ADDITIONAL_ARGS}"`). Because it is unquoted in the final `tfsec` invocation, the shell performs word-splitting and glob expansion on the value, allowing an attacker who controls the `additional_args` input to inject shell metacharacters (`;`, `$(...)`, `|`, backticks, etc.) and achieve arbitrary command execution. The offending line is: `tfsec --format="${FORMAT}" ${SOFT_FAIL} ${TFSEC_ARGS_OPTION} "${INPUT_WORKING_DIRECTORY}"`. Fix: quote the expansion as `"${TFSEC_ARGS_OPTION}"`, or use an array to pass arguments safely.

Locations:

- `entrypoint.sh:63`

### prior-fix (severity: high)

Carried forward from this version's previous harden, which fixed it; fix it again unless the code no longer has the problem. The previous harden changed entrypoint.sh without recording a finding for it, and this analysis reported nothing there. Re-apply its security changes unless the code no longer needs them. The previous patch:
```diff
diff --git a/entrypoint.sh b/entrypoint.sh
index 0d0bc0e..25ed32a 100755
--- a/entrypoint.sh
+++ b/entrypoint.sh
@@ -50,14 +50,17 @@ if [ -n "${GITHUB_WORKSPACE}" ]; then
   cd "${GITHUB_WORKSPACE}" || exit
 fi
 
-if [ -n "${INPUT_ADDITIONAL_ARGS}" ]; then
-  TFSEC_ARGS_OPTION="${INPUT_ADDITIONAL_ARGS}"
+tfsec_args=()
+
+if [ -n "${INPUT_SOFT_FAIL}" ]; then
+  tfsec_args+=(--soft-fail)
 fi
 
-if [ -n "${INPUT_SOFT_FAIL}" ]; then 
-  SOFT_FAIL="--soft-fail"
+if [ -n "${INPUT_ADDITIONAL_ARGS}" ]; then
+  while IFS= read -r -d '' t; do tfsec_args+=("$t"); done \
+    < <(printf '%s' "${INPUT_ADDITIONAL_ARGS}" | xargs printf '%s\0')
 fi
 
 FORMAT=${INPUT_FORMAT:-default}
 
-tfsec --format="${FORMAT}" ${SOFT_FAIL} ${TFSEC_ARGS_OPTION} "${INPUT_WORKING_DIRECTORY}"
+tfsec --format="${FORMAT}" "${tfsec_args[@]}" "${INPUT_WORKING_DIRECTORY}"

```

Locations:

- `entrypoint.sh`

## Iteration Notes

### Iteration 1

**Fixes applied:** script-injection, prior-fix

**Notes:**

entrypoint.sh: the tfsec command is now built from a bash array (tfsec_args) and run as tfsec --format="$FORMAT" "${tfsec_args[@]}" "$INPUT_WORKING_DIRECTORY". It no longer uses the loose SOFT_FAIL and TFSEC_ARGS_OPTION variables. --soft-fail goes in as its own array element. additional_args is a space-separated list, so it is split with an unquoted array assignment, tfsec_args+=(${INPUT_ADDITIONAL_ARGS}). That splits on whitespace and expands globs exactly as upstream's unquoted variable did, and nothing in the value gets evaluated. I chose this over the previous harden's xargs split, which handled quotes in the value differently from upstream. I didn't quote the whole list as one word because that would hand tfsec several flags as a single argument. The image installs bash (alpine plus apk add bash), so the bash shebang and array syntax will work. Nothing was tested or run.

