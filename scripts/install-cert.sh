#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "${ROOT_DIR}"

if [[ ! -f stack.env ]]; then
  echo "stack.env not found. Create it from stack.env.example first."
  exit 1
fi

set -a
source ./stack.env
set +a

: "${DOMAIN:?DOMAIN is required in stack.env}"
: "${ACME_EMAIL:?ACME_EMAIL is required in stack.env}"

mkdir -p certs

if ! command -v curl >/dev/null 2>&1; then
  echo "curl is required"
  exit 1
fi

if ! command -v socat >/dev/null 2>&1; then
  echo "socat is required for acme.sh standalone/tls-alpn mode"
  exit 1
fi

if [[ ! -d "${HOME}/.acme.sh" ]]; then
  curl https://get.acme.sh | sh -s email="${ACME_EMAIL}"
fi

source "${HOME}/.acme.sh/acme.sh.env"

docker compose down || true

"${HOME}/.acme.sh/acme.sh" --set-default-ca --server letsencrypt
"${HOME}/.acme.sh/acme.sh" --issue -d "${DOMAIN}" --alpn --keylength ec-256
"${HOME}/.acme.sh/acme.sh" --install-cert -d "${DOMAIN}" --ecc \
  --fullchain-file "${ROOT_DIR}/certs/fullchain.pem" \
  --key-file "${ROOT_DIR}/certs/privkey.pem"

chmod 600 certs/privkey.pem
chmod 644 certs/fullchain.pem

./generate-subscriptions.sh
docker compose up -d

echo "Certificate installed for ${DOMAIN}"
