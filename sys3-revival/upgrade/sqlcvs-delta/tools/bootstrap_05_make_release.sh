#!/usr/bin/env bash
# Run as a regular user in a pinned Trusty checkout with the build dependencies installed.
set -euo pipefail

if [[ $# != 1 ]]; then
    printf 'Usage: %s SOURCE_ROOT\n' "$0" >&2
    exit 2
fi
cd "$1/src"
mkdir -p lib bin

build() {
    local component=$1
    shift
    local logfile="$PWD/compile-$component.log"
    printf 'Building %s\n' "$component"
    if make -j2 -C "$component" SNR_CPPFLAGS= \
        CXXFLAGS='-pipe -O0 -fPIC -D_GNU_SOURCE -fpermissive' "$@" >"$logfile" 2>&1; then
        printf 'Built %s\n' "$component"
    else
        local status=$?
        tail -n 30 "$logfile"
        return "$status"
    fi
}

build pluto_main
build PlutoUtils -f Makefile.bootstrap
build SerializeClass
build DCE -f Makefile.bootstrap
rm -f PlutoUtils/libPlutoUtils.so lib/libPlutoUtils.so
build PlutoUtils
build MakeRelease -f Makefile.bootstrap
build MakeRelease_PrepFiles
build sql2cpp

for program in MakeRelease MakeRelease_PrepFiles sql2cpp; do
    test -x "$PWD/bin/$program"
    dependencies=$(LD_LIBRARY_PATH="$PWD/lib" ldd "$PWD/bin/$program")
    if grep -q 'not found' <<<"$dependencies"; then
        printf '%s\n' "$dependencies" >&2
        exit 1
    fi
done
