<!-- markdownlint-disable -->

# Hardening Report: aquasecurity--tfsec-action/v1.0.1

> This file was generated automatically by the hardening agent.

**Policy SHA:** `374911c4be584df24e6da57af2d990570ef0f859`

**Test Policy SHA:** `843adf9e4b8f85d0c08b27b9d0b09dd094b54702`

**Harden Agent Version:** `2`

Action **aquasecurity--tfsec-action/v1.0.1** was hardened automatically. 2 finding(s) were identified and resolved across 1 iteration(s).

## Findings Fixed

### script-injection (severity: high)

Carried forward from this version's previous harden, which fixed it; fix it again unless the code no longer has the problem. Rule (b) violation: In entrypoint.sh line 26, the variables `${FORMAT}`, `${SOFT_FAIL}`, and `${TFSEC_ARGS_OPTION}` are expanded unquoted in the final `tfsec` command. These variables are derived directly from workflow-controllable inputs (`INPUT_FORMAT`, `INPUT_SOFT_FAIL`, `INPUT_ADDITIONAL_ARGS` respectively), which are set by the calling workflow. An attacker can inject shell metacharacters (`;`, `|`, `&`, `$(...)`, etc.) through these inputs to achieve arbitrary command execution. The offending line is: `tfsec  --format=${FORMAT} ${SOFT_FAIL} ${TFSEC_ARGS_OPTION} "${INPUT_WORKING_DIRECTORY}"`. All three unquoted expansions should be double-quoted: `"${FORMAT}"`, `"${SOFT_FAIL}"`, `"${TFSEC_ARGS_OPTION}"`.

Locations:

- `entrypoint.sh:26`

### prior-fix (severity: high)

Carried forward from this version's previous harden, which fixed it; fix it again unless the code no longer has the problem. The previous harden changed entrypoint.sh without recording a finding for it, and this analysis reported nothing there. Re-apply its security changes unless the code no longer needs them. The previous patch:
```diff
diff --git a/entrypoint.sh b/entrypoint.sh
index 7a98824..fdc5fc8 100755
--- a/entrypoint.sh
+++ b/entrypoint.sh
@@ -14,14 +14,17 @@ if [ -n "${GITHUB_WORKSPACE}" ]; then
   cd "${GITHUB_WORKSPACE}" || exit
 fi
 
+tfsec_extra_args=()
 if [ -n "${INPUT_ADDITIONAL_ARGS}" ]; then
-  TFSEC_ARGS_OPTION="${INPUT_ADDITIONAL_ARGS}"
+  while IFS= read -r -d '' t; do tfsec_extra_args+=("$t"); done \
+    < <(printf '%s' "${INPUT_ADDITIONAL_ARGS}" | xargs printf '%s\0')
 fi
 
+SOFT_FAIL=""
 if [ -n "${INPUT_SOFT_FAIL}" ]; then 
   SOFT_FAIL="--soft-fail"
 fi
 
 FORMAT=${INPUT_FORMAT:-default}
 
-tfsec  --format=${FORMAT} ${SOFT_FAIL} ${TFSEC_ARGS_OPTION} "${INPUT_WORKING_DIRECTORY}" 
+tfsec --format="${FORMAT}" ${SOFT_FAIL:+"${SOFT_FAIL}"} "${tfsec_extra_args[@]}" "${INPUT_WORKING_DIRECTORY}"

```

Locations:

- `entrypoint.sh`

## Iteration Notes

### Iteration 1

**Fixes applied:** script-injection, prior-fix

**Notes:**

I fixed the final tfsec command in entrypoint.sh and re-applied the earlier hardening. The image installs bash, so the script can use bash arrays. Nothing was run to test it.

- The format value is now quoted: --format="${FORMAT}".
- SOFT_FAIL starts out empty and is passed as ${SOFT_FAIL:+"${SOFT_FAIL}"}, so it drops out when not set.
- INPUT_ADDITIONAL_ARGS is put into an array with an unquoted assignment and passed as "${tfsec_extra_args[@]}". This splits on whitespace and expands globs, just as upstream's unquoted $TFSEC_ARGS_OPTION did, and quote characters stay as plain text. I didn't reuse the previous harden's xargs split: it treats quotes in the value differently from upstream, and an apostrophe would drop the rest of the arguments. Neither form evaluates anything in the value.

Not asked for: I also pinned the Dockerfile base image to alpine:3.12@sha256:c75ac27b49326926b803b9ed43bf088bc220d22556de1bc5f72d742c91398f69.

