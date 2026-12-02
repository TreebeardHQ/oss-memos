#!/bin/sh
# Playwright storage state for $COFACTOR_AUTH_PERSONA on the copy's public origin:
# the HttpOnly memos_refresh cookie plus the access token the web app keeps in localStorage
# (without a stored token the app never asks the server who is signed in).
set -eu
persona=${COFACTOR_AUTH_PERSONA:?missing persona}
password=$(printf '%s' "$COFACTOR_PERSONAS" | jq -er --arg p "$persona" '.[$p].password')
jar=$(mktemp); trap 'rm -f "$jar"' EXIT

resp=$(jq -nc --arg u "$persona" --arg pw "$password" '{passwordCredentials: {username: $u, password: $pw}}' |
  curl -fsS -c "$jar" -H 'content-type: application/json' --data-binary @- "$PUBLIC_URL/api/auth/signin") ||
  { echo "sign-in failed for $persona" >&2; exit 1; }
token=$(printf '%s' "$resp" | jq -er .accessToken)
expires=$(printf '%s' "$resp" | jq -er .accessTokenExpireTime)

curl -fsS -H "authorization: Bearer $token" "$PUBLIC_URL/api/auth/me" |
  jq -e --arg u "$persona" '.user.username == $u' >/dev/null || { echo "identity check failed for $persona" >&2; exit 1; }

origin=$(printf '%s' "$PUBLIC_URL" | sed -E 's#^(https?://[^/]+).*#\1#')
awk -F '\t' '
  { httponly = "false" }
  /^#HttpOnly_/ { sub(/^#HttpOnly_/, ""); httponly = "true" }
  /^#/ || NF < 7 { next }
  { print $6 "\t" $7 "\t" $1 "\t" $3 "\t" $5 "\t" httponly "\t" $4 }
' "$jar" | jq -Rn --arg origin "$origin" --arg token "$token" --arg expires "$expires" '{
  cookies: [inputs | split("\t") | {
    name: .[0], value: .[1], domain: .[2], path: .[3], expires: (.[4] | tonumber | if . == 0 then -1 else . end),
    httpOnly: (.[5] == "true"), secure: (.[6] == "TRUE"), sameSite: "Lax"
  }],
  origins: [{ origin: $origin, localStorage: [
    { name: "memos_access_token", value: $token },
    { name: "memos_token_expires_at", value: $expires }
  ]}]
}'
