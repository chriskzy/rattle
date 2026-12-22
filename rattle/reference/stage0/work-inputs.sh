#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0

# Shared by the input guard and the parser's input enumeration.
stage0_crate_root() {
  (cd "$(dirname "$1")" && realpath -e --no-symlinks "$2")
}

stage0_crate_files() {
  find "${1%/*}" -name '*.rt' -print | LC_ALL=C sort
}

# The Stage 0 cache contains evaluated front-end modules, not merely object
# files. Hash the checker and the source inputs of the reference compiler,
# mount generators, MIR/backend and their proofs. Generated build/WORK
# directories are deliberately outside these roots. Follow checked-in mount
# symlinks so that their target bytes, rather than just their paths, count.
stage0_toolchain_identity() (
  local root=$1 checker=$2 model=$3 dir
  cd "$root" || return
  export LC_ALL=C
  local sources=(rattle/reference rattle/bootstrap rattle/compiler
    rattle/logic rattle/library antt/lib antt/port "$model")
  for dir in "${sources[@]}"; do
    [[ -d $dir ]] || { printf 'Stage 0 toolchain input is missing: %s\n' "$dir" >&2; return 2; }
  done
  [[ -f $checker && -x $checker ]] || {
    printf 'Stage 0 checker is not an executable file: %s\n' "$checker" >&2; return 2;
  }
  {
    printf '%s\0' 'stage0-toolchain-v1' "$checker" "$model"
    sha256sum --zero -- "$checker" || return
    find -L "${sources[@]}" -type f \( \
      -name '*.antt' -o -name '*.rt' -o -name '*.json' -o -name '*.sh' \
      -o -name '*.lock' -o -name '*.bzl' -o -name 'modules' -o -name 'sources' \
      -o -name 'imports' \) -print0 |
      sort -z | xargs -0 sha256sum --zero -- || return
  } | sha256sum | cut -d' ' -f1
)

stage0_source_identity() {
  local manifest=$1 target=$2 toolchain=$3 name path root file
  {
    printf '%s\0' "$target" "$manifest" "$toolchain" "${MAX_TYPE_DEPTH-}" "${SEARCH_DEPTH-}" \
      "${MAX_MACRO_DEPTH-}" "${SOURCE_BYTES-}" "${BATCH-}" "${BATCH_BYTES-}"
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
  local dir=$1 manifest=$2 target=$3 toolchain=$4 identity
  cd "$dir" || return
  identity=$(stage0_source_identity "$manifest" "$target" "$toolchain") || return
  if [[ -f .stage0-sources && $(cat .stage0-sources) == "$identity" ]]; then
    return
  fi
  shopt -s nullglob dotglob
  local entries=( * )
  if (( ${#entries[@]} )); then
    printf 'error: Stage 0 sources, toolchain or options differ, or WORK has no source identity: %s\nUse a fresh WORK directory. Existing build files were kept.\n' "$dir" >&2
    return 2
  fi
  printf '%s\n' "$identity" > .stage0-sources
)

# A target-specific WORK must have only one writer; use a sibling lock
# so a new WORK is still empty for the identity gate. Do not unlink the
# lock file while another process could hold its open description.
stage0_lock_work() {
  local dir=$1
  exec {stage0_work_lock_fd}<>"$dir.stage0-lock" || return
  if ! /usr/bin/lockf -t 0 "$stage0_work_lock_fd"; then
    exec {stage0_work_lock_fd}>&-
    printf 'Stage 0 WORK is already in use: %s\n' "$dir" >&2
    return 2
  fi
}

# Publish only the proved image, and keep an old executable on failure.
# The copy and rename happen in the destination directory, so a WORK on a
# different volume cannot expose a partial replacement. Compare before
# committing the rename; Apple's code signature covers bytes, not the path.
stage0_publish() (
  local image=$1 output=$2 temporary
  [[ ! -d $output ]] || return 2
  temporary=$(mktemp "$(dirname "$output")/.stage0-image.XXXXXX") || return
  trap 'rm -f -- "$temporary"' EXIT
  cp -p -- "$image" "$temporary" &&
    cmp -s -- "$image" "$temporary" &&
    mv -f -- "$temporary" "$output"
)
