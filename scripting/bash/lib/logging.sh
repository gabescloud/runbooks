#!/usr/bin/env bash
# Leveled, timestamped log functions. Source this file; don't run it.
#
# STATUS: draft
# last_verified: 2026-12-22
# applies_to: Bash 4.2+ on GNU/Linux (tested on 5.2)
# sources: https://www.gnu.org/software/bash/manual/bash.html
#
# Usage:
#   source "path/to/lib/logging.sh"
#   LOG_LEVEL=debug        # debug | info | warn | error (default: info)
#   log_info "starting"    # 2026-01-31T12:00:00Z INFO  starting
#   die "no such file" 66  # logs an error, exits 66 (default 1)
#
# Everything goes to stderr, so a script's stdout stays clean for data.

if [[ -n "${_LOGGING_SH_LOADED:-}" ]]; then return 0; fi
_LOGGING_SH_LOADED=1

_log_rank() {
  case "${1,,}" in
    debug) echo 0 ;;
    info) echo 1 ;;
    warn) echo 2 ;;
    error) echo 3 ;;
    *) echo 1 ;;
  esac
}

_log() {
  local level=$1
  shift
  if (( $(_log_rank "$level") < $(_log_rank "${LOG_LEVEL:-info}") )); then
    return 0
  fi
  local ts
  TZ=UTC0 printf -v ts '%(%Y-%m-%dT%H:%M:%SZ)T' -1
  printf '%s %-5s %s\n' "$ts" "${level^^}" "$*" >&2
}

log_debug() { _log debug "$@"; }
log_info() { _log info "$@"; }
log_warn() { _log warn "$@"; }
log_error() { _log error "$@"; }

die() {
  log_error "$1"
  exit "${2:-1}"
}
