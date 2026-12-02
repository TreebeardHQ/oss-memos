#!/bin/sh
# Makes each persona's login work: admin is the instance's first user (ADMIN),
# every other persona is a USER created by admin. Cheap on a copy: a persona
# that already signs in with its password is left alone.
set -eu
. "$(dirname "$0")/lib.sh"

for _ in $(seq 1 60); do curl -fsS -o /dev/null http://127.0.0.1:5230/healthz && break; sleep 1; done

create_user() { # name role [bearer]
  body=$(jq -nc --arg u "$1" --arg e "$(persona_email "$1")" --arg pw "$(persona_password "$1")" --arg r "$2" \
    '{username: $u, email: $e, password: $pw, role: $r, displayName: $u}')
  if [ -n "${3:-}" ]; then
    printf '%s' "$body" | curl -fsS -o /dev/null -H 'content-type: application/json' -H "authorization: Bearer $3" --data-binary @- "$API/users"
  else
    printf '%s' "$body" | curl -fsS -o /dev/null -H 'content-type: application/json' --data-binary @- "$API/users"
  fi
}

if ! admin_token=$(sign_in admin 2>/dev/null); then
  echo "creating admin (first user)" >&2
  create_user admin ADMIN
  admin_token=$(sign_in admin)
fi

for p in $(printf '%s' "$COFACTOR_PERSONAS" | jq -r 'keys[] | select(. != "admin")'); do
  if sign_in "$p" >/dev/null 2>&1; then continue; fi
  echo "creating $p" >&2
  create_user "$p" USER "$admin_token"
  sign_in "$p" >/dev/null
done
