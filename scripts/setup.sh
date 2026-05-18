#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ENV_FILE="${ROOT_DIR}/stack.env"
DOMAIN_ARG="${1:-}"
EMAIL_ARG="${2:-}"

cd "${ROOT_DIR}"

if [[ ! -f "${ENV_FILE}" ]]; then
  ./scripts/bootstrap-env.sh
fi

if [[ ! -f "${ENV_FILE}" ]]; then
  echo "failed to create stack.env"
  exit 1
fi

if [[ -n "${DOMAIN_ARG}" ]]; then
  if grep -q '^DOMAIN=' "${ENV_FILE}"; then
    sed -i.bak "s|^DOMAIN=.*|DOMAIN=${DOMAIN_ARG}|" "${ENV_FILE}"
  else
    printf '\nDOMAIN=%s\n' "${DOMAIN_ARG}" >> "${ENV_FILE}"
  fi
  rm -f "${ENV_FILE}.bak"
fi

DOMAIN_VALUE="$(awk -F= '/^DOMAIN=/{print $2}' "${ENV_FILE}" | tail -n1)"

if [[ -n "${EMAIL_ARG}" ]]; then
  if grep -q '^ACME_EMAIL=' "${ENV_FILE}"; then
    sed -i.bak "s|^ACME_EMAIL=.*|ACME_EMAIL=${EMAIL_ARG}|" "${ENV_FILE}"
  else
    printf 'ACME_EMAIL=%s\n' "${EMAIL_ARG}" >> "${ENV_FILE}"
  fi
  rm -f "${ENV_FILE}.bak"
elif [[ -n "${DOMAIN_VALUE}" && "${DOMAIN_VALUE}" != "example.com" ]]; then
  DEFAULT_EMAIL="admin@${DOMAIN_VALUE}"
  if grep -q '^ACME_EMAIL=' "${ENV_FILE}"; then
    sed -i.bak "s|^ACME_EMAIL=.*|ACME_EMAIL=${DEFAULT_EMAIL}|" "${ENV_FILE}"
  else
    printf 'ACME_EMAIL=%s\n' "${DEFAULT_EMAIL}" >> "${ENV_FILE}"
  fi
  rm -f "${ENV_FILE}.bak"
fi

mkdir -p certs subscriptions

if [[ -n "${DOMAIN_VALUE}" && "${DOMAIN_VALUE}" != "example.com" ]]; then
  echo "domain detected: ${DOMAIN_VALUE}"
  echo "requesting certificate and starting stack..."
  ./scripts/install-cert.sh
else
  echo "no usable domain set, skipping certificate setup"
  echo "edit stack.env later and run ./scripts/install-cert.sh when your domain is ready"
fi
