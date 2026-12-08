#!/usr/bin/env bash
# This test reads the staged database and builds one package without installing it.
set -euo pipefail

if [[ $# != 3 ]]; then
    printf 'Usage: %s SOURCE_ROOT LOCAL_SQL_READER SCRATCH_DIRECTORY\n' "$0" >&2
    exit 2
fi
source_root=$(readlink -f -- "$1")
reader=$2
mkdir -- "$3"
work=$(readlink -f -- "$3")
# MakeRelease passes these paths through a shell internally.
if [[ ! "$source_root" =~ ^/[A-Za-z0-9_./-]+$ || ! "$work" =~ ^/[A-Za-z0-9_./-]+$ ]]; then
    printf 'Use source and scratch paths without shell metacharacters.\n' >&2
    exit 2
fi

export LD_LIBRARY_PATH="$source_root/src/lib"
export arch=i386
tool="$source_root/src/bin/MakeRelease"
mkdir -- "$work/input" "$work/selection" "$work/package"
common=(-h localhost -u "$reader" -D lmce_2016_step5_candidate
    -b -d -V -a -o 21 -r 25 -v 1 -s "$source_root" -n "$work/input")

cd "$work/selection"
"$tool" "${common[@]}" -c -k 133,134,154,801,888,927 -O "$PWD/out" > run.log 2>&1
grep -Fq 'Found the following 6 packages:' run.log
grep -Fq 'Not committing database changes' run.log
for pk in 4503 4505 4461 4606 4781 4871; do
    grep -Eq "Source[^0-9]*$pk([^0-9]|$)" run.log
done

cd "$work/package"
"$tool" "${common[@]}" -k 580 -O "$PWD/out" > run.log 2>&1
grep -Fq 'dpkg-buildpackage returned 0' run.log
deb=$(find "$PWD/out" -type f -name 'pluto-capture-card-scripts_*.deb')
test -f "$deb"
test "$(dpkg-deb -f "$deb" Package)" = pluto-capture-card-scripts
test "$(dpkg-deb -f "$deb" Architecture)" = i386
dpkg-deb -x "$deb" "$work/payload"
scripts=("$source_root"/src/Setup_CaptureCards/*.sh)
test "${#scripts[@]}" = 13
test "$(find "$work/payload/usr/pluto/bin" -maxdepth 1 -type f -name '*.sh' | wc -l)" = 13
for source in "${scripts[@]}"; do
    destination="$work/payload/usr/pluto/bin/${source##*/}"
    test -x "$destination"
    cmp "$source" "$destination"
done
printf 'All %s packaged scripts match the pinned source.\n' "${#scripts[@]}"
dpkg-deb -f "$deb" Package Version Architecture
sha256sum "$deb"
