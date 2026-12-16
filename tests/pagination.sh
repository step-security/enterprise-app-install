#!/usr/bin/env bash
# Run from the repository root with bash tests/pagination.sh.
set -euo pipefail
source ./list-installations.sh

curl() {
  local url=${!#} page start
  [[ "$url" == *'?per_page=100&page='* ]] || return 1
  page=${url##*=}
  start=$(((page - 1) * 100))
  if [[ $page == 2 && $failure == http ]]; then
    printf '{}\n503'
  elif [[ $page == 2 && $failure == malformed ]]; then
    printf '{}\n200'
  else
    jq -cn --argjson start "$start" --argjson total "$total" \
      '[range($start; ([$start + 100, $total] | min)) | {id: .}]'
    printf '\n200'
  fi
}

failure=""
for total in 0 1 99 100 101 200 201; do
  result=$(list_installations https://example.org/installations token)
  jq -e --argjson total "$total" 'map(.id) == [range($total)]' <<< "$result" >/dev/null
done

for failure in http malformed; do
  if result=$(list_installations https://example.org/installations token); then
    echo "Expected failure on page two" >&2
    exit 1
  fi
  [[ -z "$result" ]]
done
