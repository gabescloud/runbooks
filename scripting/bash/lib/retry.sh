#!/usr/bin/env bash
# Retry a command with exponential backoff and full jitter. Source this file; don't run it.
#
# STATUS: draft
# last_verified: 2026-12-22
# applies_to: Bash 4.2+ on GNU/Linux (tested on 5.2)
# sources: https://aws.amazon.com/blogs/architecture/exponential-backoff-and-jitter/
#
# Usage:
#   source "path/to/lib/retry.sh"
#   retry curl -fsS https://example.com/health
#   RETRY_MAX_ATTEMPTS=8 RETRY_MAX_DELAY=60 retry some_function arg
#
# Settings (environment or shell variables):
#   RETRY_MAX_ATTEMPTS  total tries, including the first (default 5)
#   RETRY_BASE_DELAY    ceiling in whole seconds for the first wait (default 1)
#   RETRY_MAX_DELAY     ceiling in whole seconds for any wait (default 30)
#   RETRY_FATAL_CODES   space-separated exit codes that stop at once (default "100")
#
# The wait is random between 0 and min(RETRY_MAX_DELAY, RETRY_BASE_DELAY * 2^(attempt-1)).
# To mark an error as not worth retrying, wrap the command in a function that returns
# 100, or list the command's own code in RETRY_FATAL_CODES.
# Returns the exit code of the last try.
#
# The command must be safe to run twice. Bash ignores `set -e` inside a function
# called through retry, so check errors explicitly in it.

if [[ -n "${_RETRY_SH_LOADED:-}" ]]; then return 0; fi
_RETRY_SH_LOADED=1

retry() {
  local max=${RETRY_MAX_ATTEMPTS:-5} base=${RETRY_BASE_DELAY:-1} cap=${RETRY_MAX_DELAY:-30}
  local fatal=" ${RETRY_FATAL_CODES:-100} "
  local attempt=1 rc ceiling ms

  if (( $# == 0 )); then
    echo "retry: no command given" >&2
    return 2
  fi

  while true; do
    rc=0
    "$@" || rc=$?
    if (( rc == 0 )); then return 0; fi

    if [[ "$fatal" == *" $rc "* ]]; then
      echo "retry: exit code $rc is not retryable: $1" >&2
      return "$rc"
    fi
    if (( attempt >= max )); then
      echo "retry: gave up after $attempt attempts (exit code $rc): $1" >&2
      return "$rc"
    fi

    # Cap the exponent so a large attempt count can't overflow.
    ceiling=$(( base * (1 << (attempt < 20 ? attempt - 1 : 19)) ))
    if (( ceiling > cap )); then ceiling=$cap; fi
    # RANDOM is 15 bits, so combine two draws.
    ms=$(( (RANDOM * 32768 + RANDOM) % (ceiling * 1000 + 1) ))
    printf 'retry: attempt %d/%d failed (exit code %d), waiting %d.%03ds\n' \
      "$attempt" "$max" "$rc" $(( ms / 1000 )) $(( ms % 1000 )) >&2
    sleep "$(printf '%d.%03d' $(( ms / 1000 )) $(( ms % 1000 )))"
    attempt=$(( attempt + 1 ))
  done
}
