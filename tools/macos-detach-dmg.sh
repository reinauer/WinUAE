#!/usr/bin/env bash
set -eu

mount_dir="${1:?missing mount point}"
max_attempts=4
for ((attempt = 1; attempt <= max_attempts; attempt++)); do
    if hdiutil detach "${mount_dir}" >&2; then
        exit 0
    else
        status=$?
    fi
    if ((status != 16 || attempt == max_attempts)); then
        exit "${status}"
    fi
    echo "Volume ${mount_dir} is busy. Retrying detach in one second (${attempt}/${max_attempts})." >&2
    sleep 1
done
