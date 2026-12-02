# Shared helpers. Persona name = Memos username.
API="http://127.0.0.1:5230/api"

persona_password() {
  printf '%s' "$COFACTOR_PERSONAS" | jq -er --arg p "$1" '.[$p].password'
}
persona_email() {
  printf '%s' "$COFACTOR_PERSONAS" | jq -er --arg p "$1" '.[$p].email'
}

# Prints an access token for the persona, or fails.
sign_in() {
  jq -nc --arg u "$1" --arg pw "$(persona_password "$1")" \
    '{passwordCredentials: {username: $u, password: $pw}}' |
    curl -fsS -H 'content-type: application/json' --data-binary @- "$API/auth/signin" |
    jq -er .accessToken
}
