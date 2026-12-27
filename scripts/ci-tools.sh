#!/bin/sh
# Put pinned versions of the check tools into a folder: ci-tools.sh FOLDER
# For the pipeline: Homebrew has no finished packages for Intel Macs anymore.
set -eu

mkdir -p "$1"
cd "$1"

fetch() { # URL SHA256 FILE
  curl -fsSL --retry 3 --max-time 120 -o "$3" "$1"
  echo "$2  $3" | shasum -a 256 -c -
}

case $(uname -m) in
arm64)
  shellcheck=aarch64 shellcheck_sum=c014f7e5f766d68c9ce6f2cd322f8c2b7e531dc7ad7f008b30ec76b6d606a307
  shfmt=arm64 shfmt_sum=f47c095e05b61181986ae2043ff5025b6b7232ac194a75f519ab3f8e364653a9
  ;;
*)
  shellcheck=x86_64 shellcheck_sum=5d7d970bb3b1f4bbc085bb832931732628969873df9e13678cd0204ab540fc65
  shfmt=amd64 shfmt_sum=443074cbeda9421d3733e33f2600f918f92a0e3386dfd012379a7c933f06e89d
  ;;
esac

github=https://github.com
fetch "$github/koalaman/shellcheck/releases/download/v0.12.0/shellcheck-v0.12.0.darwin.$shellcheck.tar.gz" "$shellcheck_sum" shellcheck.tar.gz
tar -xzf shellcheck.tar.gz
fetch "$github/mvdan/sh/releases/download/v3.15.0/shfmt_v3.15.0_darwin_$shfmt" "$shfmt_sum" shfmt
git init -q bats
git -C bats fetch -q --depth 1 "$github/bats-core/bats-core" eb7f42f8d608ac693d7a4b67474f6714ea68cfc5 # v1.14.0
git -C bats checkout -q FETCH_HEAD

mkdir bin
mv shellcheck-v0.12.0/shellcheck shfmt bin/
chmod +x bin/*
ln -s ../bats/bin/bats bin/bats
