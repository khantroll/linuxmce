#!/usr/bin/env bash
set -euo pipefail
if [[ "${1:-}" == "info" ]]; then
    target="${2:-/var/lmce-build/svn/trunk}"
    printf 'Path: %s\nURL: file://%s\nRevision: 30000\nLast Changed Rev: 30000\n' "$target" "$target"
    exit 0
fi
printf 'svn shim: unsupported subcommand %s (pinned git archive ad6fca0e0c)\n' "${1:-}" >&2
exit 1
