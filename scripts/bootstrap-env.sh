#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ENV_FILE="${ROOT_DIR}/stack.env"
EXAMPLE_FILE="${ROOT_DIR}/stack.env.example"

if [[ -f "${ENV_FILE}" ]]; then
  echo "stack.env already exists: ${ENV_FILE}"
  exit 0
fi

if ! command -v uuidgen >/dev/null 2>&1; then
  echo "uuidgen is required"
  exit 1
fi

if ! command -v openssl >/dev/null 2>&1; then
  echo "openssl is required"
  exit 1
fi

if ! command -v docker >/dev/null 2>&1; then
  echo "docker is required"
  exit 1
fi

UUID_VALUE="$(uuidgen | tr '[:upper:]' '[:lower:]')"
SHORT_ID_VALUE="$(openssl rand -hex 4)"
HY2_PASSWORD_VALUE="$(openssl rand -hex 12)"
TROJAN_PASSWORD_VALUE="$(openssl rand -hex 12)"

KEYPAIR="$(docker run --rm ghcr.io/sagernet/sing-box:latest generate reality-keypair)"
PRIVATE_KEY_VALUE="$(printf '%s\n' "${KEYPAIR}" | awk -F': ' '/PrivateKey/ {print $2}')"
PUBLIC_KEY_VALUE="$(printf '%s\n' "${KEYPAIR}" | awk -F': ' '/PublicKey/ {print $2}')"

cp "${EXAMPLE_FILE}" "${ENV_FILE}"

sed -i.bak \
  -e "s|UUID=00000000-0000-0000-0000-000000000000|UUID=${UUID_VALUE}|" \
  -e "s|REALITY_PRIVATE_KEY=REPLACE_WITH_REALITY_PRIVATE_KEY|REALITY_PRIVATE_KEY=${PRIVATE_KEY_VALUE}|" \
  -e "s|REALITY_PUBLIC_KEY=REPLACE_WITH_REALITY_PUBLIC_KEY|REALITY_PUBLIC_KEY=${PUBLIC_KEY_VALUE}|" \
  -e "s|SHORT_ID=REPLACE_WITH_SHORT_ID|SHORT_ID=${SHORT_ID_VALUE}|" \
  -e "s|HY2_PASSWORD=REPLACE_WITH_HY2_PASSWORD|HY2_PASSWORD=${HY2_PASSWORD_VALUE}|" \
  -e "s|TROJAN_PASSWORD=REPLACE_WITH_TROJAN_PASSWORD|TROJAN_PASSWORD=${TROJAN_PASSWORD_VALUE}|" \
  "${ENV_FILE}"
rm -f "${ENV_FILE}.bak"

chmod 600 "${ENV_FILE}"
echo "Generated ${ENV_FILE}"
echo "Fill in DOMAIN and ACME_EMAIL before requesting certificates."
