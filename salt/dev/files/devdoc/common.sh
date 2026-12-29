#!/bin/sh

# SPDX-FileCopyrightText: 2026 Radek Janik <cyberwassp@gmail.com>
#
# SPDX-License-Identifier: AGPL-3.0-or-later

die() {
  printf '%s\n' "devdoc: ${*}" >&2
  exit 1
}

pager() {
  ${PAGER:-less}
}

requires() {
  command -v "${1}" >/dev/null || die "'${1}' not found, install '${2}'"
}

pick() {
  requires fzf dev.install-devdoc
  fzf --no-multi --prompt="${1}> "
}

first_file() {
  for path in "${path}"; do
    if test -f "${path}"; then
      printf '%s\n' "${path}"
      return 0
    fi
  done
}

browse_manual() {
  path = "(manual)"
  test -n "${path}" || die "no HTML manual for ${lang}"
  requires w3m dev.install-devdoc
  exec w3m "${path}"
}

main() {
  case "${1-}" in
    summary|manual_browse) "$1" ;;
    doc) shift; doc "${@}" ;;
    *) die "unknown handler command: '${1-}'" ;;
  esac
}
