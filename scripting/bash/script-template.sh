#!/usr/bin/env bash
# Starter script: compress *.log files older than N days in one directory.
# Copy it, then replace the example work in main().
#
# STATUS: draft
# last_verified: 2026-12-22
# applies_to: Bash 4.2+ on GNU/Linux (tested on 5.2)
# sources: https://www.gnu.org/software/bash/manual/bash.html
#
# Usage: script-template.sh [-n] [-v] [-d DAYS] DIRECTORY
# Run with --help for details.

set -Eeuo pipefail

SCRIPT_NAME=$(basename "${BASH_SOURCE[0]}")
SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
readonly SCRIPT_NAME SCRIPT_DIR

# shellcheck source=lib/logging.sh
source "$SCRIPT_DIR/lib/logging.sh"

DRY_RUN=false
DAYS=7
WORK_DIR=""

usage() {
  cat <<EOF
Usage: $SCRIPT_NAME [options] DIRECTORY

Compress *.log files in DIRECTORY that were last modified more than DAYS days ago.

Options:
  -d, --days DAYS   age in days (default: $DAYS)
  -n, --dry-run     print what would change, change nothing
  -v, --verbose     show debug messages
  -h, --help        show this help

Exit codes: 0 success, 1 failure, 64 bad usage
EOF
}

cleanup() {
  local rc=$?
  if [[ -n "$WORK_DIR" ]]; then rm -rf -- "$WORK_DIR"; fi
  exit "$rc"
}

on_error() {
  log_error "line $2: '$3' exited with $1"
}

# Run a command, or only print it in dry-run mode.
run() {
  if [[ "$DRY_RUN" == true ]]; then
    log_info "[dry-run] $(printf '%q ' "$@")"
  else
    "$@"
  fi
}

usage_error() {
  log_error "$1"
  usage >&2
  exit 64
}

parse_args() {
  # getopts only knows short options, so translate the long ones first.
  local arg args=() literal=false
  for arg in "$@"; do
    if [[ "$literal" == true ]]; then args+=("$arg"); continue; fi
    case "$arg" in
      --) literal=true; args+=("$arg") ;;
      --days) args+=(-d) ;;
      --days=*) args+=(-d "${arg#*=}") ;;
      --dry-run) args+=(-n) ;;
      --verbose) args+=(-v) ;;
      --help) args+=(-h) ;;
      --*) usage_error "unknown option: $arg" ;;
      *) args+=("$arg") ;;
    esac
  done
  set -- "${args[@]+"${args[@]}"}"

  local opt OPTIND=1
  while getopts ':d:nvh' opt; do
    case "$opt" in
      d) DAYS=$OPTARG ;;
      n) DRY_RUN=true ;;
      v) LOG_LEVEL=debug ;;
      h) usage; exit 0 ;;
      :) usage_error "option -$OPTARG needs a value" ;;
      *) usage_error "unknown option: -$OPTARG" ;;
    esac
  done
  shift $((OPTIND - 1))

  if (( $# != 1 )); then usage_error "expected one DIRECTORY, got $#"; fi
  if [[ ! "$DAYS" =~ ^[0-9]+$ ]]; then usage_error "DAYS must be a whole number: $DAYS"; fi
  TARGET_DIR=$1
}

main() {
  parse_args "$@"
  if [[ ! -d "$TARGET_DIR" ]]; then die "not a directory: $TARGET_DIR"; fi

  WORK_DIR=$(mktemp -d)
  log_debug "work directory: $WORK_DIR"

  # Write to a file first: a failing find inside <(...) would go unnoticed.
  find "$TARGET_DIR" -maxdepth 1 -type f -name '*.log' -mtime "+$DAYS" -print0 > "$WORK_DIR/files"

  local file count=0
  while IFS= read -r -d '' file; do
    run gzip -- "$file"
    count=$((count + 1))
  done < "$WORK_DIR/files"

  if [[ "$DRY_RUN" == true ]]; then
    log_info "$count file(s) would be compressed"
  else
    log_info "$count file(s) compressed"
  fi
}

trap cleanup EXIT
trap 'on_error "$?" "$LINENO" "$BASH_COMMAND"' ERR

main "$@"
