#!/bin/sh

## SPDX-FileCopyrightText: 2026 Radek Janik <cyberwassp@gmail.com>
##
## SPDX-License-Identifier: AGPL-3.0-or-later

## Check that each state in "include" and in "- sls:" requisites exists. All
## state files are always checked, because removing a state breaks files that
## did not change.
set -eu

command -v git >/dev/null ||
  { printf '%s\n' "Missing program: git" >&2; exit 1; }
repo_toplevel="$(git rev-parse --show-toplevel)"
test -d "${repo_toplevel}" || exit 1
cd "${repo_toplevel}"
unset repo_toplevel
./scripts/requires-program.sh awk find sort

tmpdir="$(mktemp -d)"
trap 'rm -rf -- "${tmpdir}"' EXIT INT HUP QUIT ABRT
states="${tmpdir}/states"
files="${tmpdir}/files"
find salt -type f -name '*.sls' >"${states}"
find salt -type f -name '*.sls' >"${files}"
sort -o "${files}" -- "${files}"
## A submodule that is not checked out is an empty directory. Its states are
## unknown, not missing.
find salt -mindepth 1 -maxdepth 1 -type d -empty >"${tmpdir}/empty"

awk -v states="${states}" -v files="${files}" -v empty="${tmpdir}/empty" -- '
  function to_state(path) {
    sub(/^salt\//, "", path)
    sub(/\.sls$/, "", path)
    sub(/\/init$/, "", path)
    gsub(/\//, ".", path)
    return path
  }

  ## Remove Jinja comments, which can span lines, and YAML comments.
  function strip(line,    out, pos) {
    out = ""
    while (line != "") {
      if (in_comment) {
        pos = index(line, "#}")
        if (!pos) return out
        line = substr(line, pos + 2)
        in_comment = 0
      } else {
        pos = index(line, "{#")
        if (!pos) { out = out line; break }
        out = out substr(line, 1, pos - 1)
        line = substr(line, pos + 2)
        in_comment = 1
      }
    }
    sub(/^[ \t]*#.*/, "", out)
    sub(/[ \t]+#.*/, "", out)
    sub(/[ \t]+$/, "", out)
    return out
  }

  function check(name,    top) {
    gsub(/["\047]/, "", name)
    ## A macro runs with the path of the state that calls it.
    if (file ~ /^salt\/utils\/macros\// && name ~ /\{\{/) return
    gsub(/\{\{-?[ \t]*(slsdotpath|sls_path)[ \t]*-?\}\}/, dir, name)
    if (name ~ /^\./) name = dir name
    ## Not known without rendering: other Jinja, and globs.
    if (name == "" || name ~ /[{}*]/) return
    top = name
    sub(/\..*/, "", top)
    if (top in skip || name in known) return
    printf "%s:%d: missing state: %s\n", file, nr, name
    fail = 1
  }

  function parse(line) {
    if (line ~ /^[ \t]*- sls:/) {
      sub(/^[ \t]*- sls:[ \t]*/, "", line)
      check(line)
      return
    }
    if (line ~ /^include:/) { in_include = 1; return }
    if (!in_include || line == "" || line ~ /^[ \t]*\{%/) return
    if (line !~ /^[ \t]*- /) { in_include = 0; return }
    if (line ~ /:([ \t]|$)/) return
    sub(/^[ \t]*- +/, "", line)
    check(line)
  }

  BEGIN {
    while ((getline path < states) > 0) known[to_state(path)] = 1
    while ((getline path < empty) > 0) skip[to_state(path)] = 1
    ## Shipped with Qubes OS in dom0.
    skip["qvm"] = 1
    while ((getline file < files) > 0) {
      dir = file
      sub(/\/[^\/]*$/, "", dir)
      dir = to_state(dir)
      in_include = 0
      nr = 0
      in_comment = 0
      while ((getline line < file) > 0) {
        nr++
        parse(strip(line))
      }
      close(file)
    }
    exit fail
  }' >&2
