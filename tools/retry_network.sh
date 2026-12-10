#!/usr/bin/env bash
# Retry only classified temporary transport failures, not syntax/build errors.
# Do not bypass repository access controls, ignore integrity errors or retry 403.
set -euo pipefail
log="$1"
shift
[[ $# -gt 0 ]]
for attempt in 1 2 3; do
  echo "Attempt $attempt/3: $1"
  set +e
  "$@" 2>&1 | tee "$log.attempt-$attempt"
  statuses=("${PIPESTATUS[@]}")
  set -e
  cp "$log.attempt-$attempt" "$log"
  result="${statuses[0]}"
  if [[ "${statuses[1]}" != 0 ]]; then exit "${statuses[1]}"; fi
  if [[ "$result" == 0 ]]; then exit 0; fi
  if [[ "$attempt" == 3 ]]; then exit "$result"; fi
  if grep -Eqi 'checksum mismatch|signature verification failed|certificate verify failed|PKIX path building failed|status code 403|HTTP[^ ]* 403|permission denied|parse error|compilation error' "$log"; then
    exit "$result"
  fi
  if ! grep -Eqi 'status code (429|502|503|504)|HTTP[^ ]* (429|502|503|504)|Too Many Requests|Read timed out|Connection timed out|Connection reset|Temporary failure in name resolution|UnknownHostException|SocketTimeoutException|Could not resolve host|Temporary network failure' "$log"; then
    exit "$result"
  fi
  # Respect a substantial cooldown rather than hammering shared infrastructure.
  delay=$((30*attempt*attempt))
  echo "::warning::Transient dependency/network failure; retry after ${delay}s."
  sleep "$delay"
done
