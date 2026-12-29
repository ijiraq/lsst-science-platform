#!/usr/bin/env bash
# Check a checkout without Docker, network access or registry credentials.
set -euo pipefail
cd "$(dirname "$0")"
for script in src/*.sh src/jupyter src/rubin-login check.sh; do
    bash -n "$script"
done
python3 -m py_compile label_artifacts.py src/*.py
cmp src/Welcome.md arc-projects-LSST/Welcome.md
for source in $(awk '/^COPY / { print $(NF-1) }' Dockerfile); do
    test -f "$source" || { echo "Missing Dockerfile input $source" >&2; exit 1; }
done
for version in latest_daily latest_release; do
    plan=$(make -n deploy VERSION="$version" BASE_IMAGE=local/probe \
        RESOURCES_VER=test DAF_BUTLER_VER=test OBS_SUBARU_VER=test METADATA_FILE=meta)
    for name in notebook webterm t3code; do
        grep -Fq -- "-t images.canfar.net/lsst/$name:$version " <<< "$plan"
    done
    for metadata in meta meta.t3code; do
        grep -Fq -- "--metadata-file=$metadata --push" <<< "$plan"
    done
done
