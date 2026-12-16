#!/usr/bin/env bash

# Both installation list endpoints return arrays and support page/per_page.
list_installations() {
  local url=$1 token=$2 page=1 per_page=100
  local response status body count pages=""
  while :; do
    response=$(curl -sS -w '\n%{http_code}' \
      -H "Authorization: Bearer $token" \
      -H "Accept: application/vnd.github+json" \
      -H "X-GitHub-Api-Version: 2022-11-28" \
      "$url?per_page=$per_page&page=$page") || return 1

    status=${response##*$'\n'}
    body=${response%$'\n'*}
    if [ "$status" != 200 ]; then
      echo "Failed to list installations at $url (page $page, HTTP $status)" >&2
      if [ "$status" = 404 ]; then
        echo "Check the enterprise slug and organization name in organizations.txt" >&2
      fi
      return 1
    fi
    count=$(jq -er 'select(type == "array") | length' <<< "$body") || return 1
    pages+="$body"$'\n'
    if [ "$count" -lt "$per_page" ]; then
      break
    fi
    page=$((page + 1))
  done

  jq -cs 'add' <<< "$pages"
}
