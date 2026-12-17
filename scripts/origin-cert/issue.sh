#!/usr/bin/env bash
# Issue (or renew) the shared loopback wildcard certificate for
# *.r.pulsealkaid.com and publish it for the clients under
# origins/r.pulsealkaid.com/ (fullchain.pem, key.pem, identity.p12).
#
# Requires:
#   - DNS records for *.r.pulsealkaid.com -> 127.0.0.1 (A) and ::1 (AAAA),
#     DNS-only (no Cloudflare proxy) — add once in the Cloudflare dashboard.
#   - CLOUDFLARE_DNS_API_TOKEN in the environment: a Cloudflare API token with
#     Zone:Read + DNS:Edit on pulsealkaid.com. Never commit the token.
#   - docker (amd64/arm64) with network access, or lego v5 on PATH.
#
# The published private key is intentionally public: the wildcard namespace
# only resolves to loopback, so it enables no network man-in-the-middle.
# See raemote_cli/docs/threat-model.md.
set -euo pipefail

DOMAIN="r.pulsealkaid.com"
REPO_ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
OUT="$REPO_ROOT/origins/$DOMAIN"
ACME_HOME="${ACME_HOME:-${HOME}/.raemote-acme}"
EMAIL="${ACME_EMAIL:-admin@pulsealkaid.com}"
PKCS12_PASSPHRASE="raemote-loopback"

if [[ -z "${CLOUDFLARE_DNS_API_TOKEN:-}" ]]; then
  echo "error: set CLOUDFLARE_DNS_API_TOKEN (Zone:Read + DNS:Edit on pulsealkaid.com)" >&2
  exit 1
fi

mkdir -p "$ACME_HOME" "$OUT"

if command -v lego >/dev/null 2>&1; then
  LEGO_PATH="$ACME_HOME"
  # lego v5 moved global flags (including --accept-tos) under `run`.
  if lego --version 2>&1 | grep -qE 'version v?5(\.|$)'; then
    run_lego() { lego run "$@"; }
  else
    run_lego() { lego "$@" run; }
  fi
else
  LEGO_PATH="/data"
  # Pin the v5.10.3 image digest; `latest` moved to v5 and changed the CLI.
  run_lego() {
    # Run as the host user: lego creates its storage folders 0700 and files
    # 0600, so files written as root would be unreadable to the workflow.
    docker run --rm --user "$(id -u):$(id -g)" -v "$ACME_HOME:/data" \
      -e CLOUDFLARE_DNS_API_TOKEN \
      -e CLOUDFLARE_ZONE_API_TOKEN \
      goacme/lego@sha256:0fa29493509862be957ae838f71b1694dc62f57bd39deedad339b9d62d43bbf3 run "$@"
  }
fi

run_lego --accept-tos --email "$EMAIL" --dns cloudflare \
  --domains "*.${DOMAIN}" --path "$LEGO_PATH"

CERT_FILE="$ACME_HOME/certificates/_.${DOMAIN}.crt"
KEY_FILE="$ACME_HOME/certificates/_.${DOMAIN}.key"
if [[ ! -f "$CERT_FILE" || ! -f "$KEY_FILE" ]]; then
  echo "error: lego did not produce $CERT_FILE / $KEY_FILE" >&2
  exit 1
fi

install -m 644 "$CERT_FILE" "$OUT/fullchain.pem"
install -m 644 "$KEY_FILE" "$OUT/key.pem"

# Apple's LibreSSL cannot export an importable identity from an EC key +
# chain (SecPKCS12Import returns no identity), so build the PKCS#12 with
# OpenSSL 3 and keep the leaf separate from its intermediates.
OPENSSL="${OPENSSL:-openssl}"
if ! "$OPENSSL" version 2>/dev/null | grep -qE 'OpenSSL [3-9]\.'; then
  for candidate in /opt/homebrew/opt/openssl@3/bin/openssl /usr/local/opt/openssl@3/bin/openssl; do
    if [ -x "$candidate" ]; then
      OPENSSL="$candidate"
      break
    fi
  done
fi
if ! "$OPENSSL" version 2>/dev/null | grep -qE 'OpenSSL [3-9]\.'; then
  echo "error: need OpenSSL 3+ to build identity.p12 (set OPENSSL=/path/to/openssl3)" >&2
  exit 1
fi
WORK="$(mktemp -d)"
awk -v leaf="$WORK/leaf.pem" -v chain="$WORK/chain.pem" '
  /-----BEGIN CERTIFICATE-----/ { n++ }
  { if (n == 1) print > leaf; else if (n > 1) print > chain }
' "$OUT/fullchain.pem"
"$OPENSSL" pkcs12 -export \
  -in "$WORK/leaf.pem" -inkey "$OUT/key.pem" -certfile "$WORK/chain.pem" \
  -out "$OUT/identity.p12" -passout "pass:${PKCS12_PASSPHRASE}" \
  -name "Raemote Loopback"
rm -rf "$WORK"
chmod 644 "$OUT/identity.p12"

echo "published $OUT/{fullchain.pem,key.pem,identity.p12}"
echo "commit origins/$DOMAIN in raemote_site so GitHub Pages serves the renewed bundle."
