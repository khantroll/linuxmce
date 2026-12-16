#!/bin/bash
# Sandboxed apt check of /var/lmce-build/repo/1404: signed (with key) and refused (without key).
R=/var/lmce-build/repo/1404; X=/var/lmce-build/repo-work/apttest
run() { # $1 = trusted keyring or empty
  rm -rf $X; mkdir -p $X/lists/partial $X/cache/archives/partial $X/etc/trusted.gpg.d
  echo "deb file:$R/ trusty main" > $X/etc/sources.list
  [ -n "$1" ] && cp $1 $X/etc/trusted.gpg.d/lmce.gpg
  A="-o Dir::Etc::SourceList=$X/etc/sources.list -o Dir::Etc::SourceParts=/nonexistent -o Dir::Etc::Trusted=$X/etc/trusted.gpg -o Dir::Etc::TrustedParts=$X/etc/trusted.gpg.d -o Dir::State::Lists=$X/lists -o Dir::Cache=$X/cache -o Debug::NoLocking=1"
  apt-get $A update 2>&1 | grep -E -i 'warn|err|NO_PUBKEY|Get|Ign|Hit' | head -5
  apt-cache $A policy lmce-install-scripts pluto-boot-scripts | grep -E '^[a-z]|Candidate'
  apt-get $A -s --no-install-recommends install lmce-install-scripts 2>&1 | grep -i -E 'authenticat' | head -2 || true
}
echo "== with key"; run $R/linuxmce-revival-archive.gpg
echo "== without key"; run ""
rm -rf $X
