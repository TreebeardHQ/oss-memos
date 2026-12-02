#!/bin/sh
set -eu
. "$(dirname "$0")/../lib.sh"
token=$(sign_in "$INPUT_AS")
jq -nc --arg c "$INPUT_CONTENT" --arg v "${INPUT_VISIBILITY:-PRIVATE}" '{content: $c, visibility: $v}' |
  curl -fsS -H 'content-type: application/json' -H "authorization: Bearer $token" --data-binary @- "$API/memos" |
  jq -c '{memo_name: .name}'
