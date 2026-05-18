#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "${ROOT_DIR}"

if [[ ! -f stack.env ]]; then
  echo "stack.env not found."
  exit 1
fi

set -a
source ./stack.env
set +a

: "${DOMAIN:?DOMAIN is required in stack.env}"

if [[ ! -x "${HOME}/.acme.sh/acme.sh" ]]; then
  echo "acme.sh is not installed"
  exit 1
fi

docker compose down || true

"${HOME}/.acme.sh/acme.sh" --renew -d "${DOMAIN}" --ecc --alpn
"${HOME}/.acme.sh/acme.sh" --install-cert -d "${DOMAIN}" --ecc \
  --fullchain-file "${ROOT_DIR}/certs/fullchain.pem" \
  --key-file "${ROOT_DIR}/certs/privkey.pem"

chmod 600 certs/privkey.pem
chmod 644 certs/fullchain.pem

./generate-subscriptions.sh
docker compose up -d

echo "Certificate renewed for ${DOMAIN}"
