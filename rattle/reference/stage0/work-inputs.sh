#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0

# Shared by the input guard and the parser's input enumeration.
stage0_crate_root() {
  (cd "$(dirname "$1")" && realpath -e --no-symlinks "$2")
}

stage0_crate_files() {
  find "${1%/*}" -name '*.rt' -print | sort
}

stage0_source_identity() {
  local manifest=$1 target=$2 name path root file
  {
    printf '%s\0' "$target" "$manifest" "${MAX_TYPE_DEPTH-}" "${SEARCH_DEPTH-}" \
      "${MAX_MACRO_DEPTH-}" "${SOURCE_BYTES-}"
    sha256sum -- "$manifest" || return
    while read -r name path _ || [[ $name ]]; do
      root=$(stage0_crate_root "$manifest" "$path") || return
      printf '%s\0' "$root"
      # A failed enumeration must not yield a usable partial identity.
      stage0_crate_files "$root" | while IFS= read -r file; do
        sha256sum -- "$file" || exit
      done || return
    done < "$manifest"
  } | sha256sum | cut -d' ' -f1
}

stage0_guard_work() (
  local dir=$1 manifest=$2 target=$3 identity
  cd "$dir" || return
  identity=$(stage0_source_identity "$manifest" "$target") || return
  if [[ -f .stage0-sources && $(cat .stage0-sources) == "$identity" ]]; then
    return
  fi
  shopt -s nullglob dotglob
  local entries=( * )
  if (( ${#entries[@]} )); then
    printf 'error: Stage 0 sources or options differ, or WORK has no source identity: %s\nUse a fresh WORK directory. Existing build files were kept.\n' "$dir" >&2
    return 2
  fi
  printf '%s\n' "$identity" > .stage0-sources
)
