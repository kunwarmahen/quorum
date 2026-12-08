#!/bin/sh
# Start uvicorn, enabling HTTPS automatically when a cert is mounted.
#
# TLS is opt-in: if a cert + key exist (default /certs/cert.pem and
# /certs/key.pem, overridable via SSL_CERTFILE / SSL_KEYFILE) the app serves
# HTTPS; otherwise it falls back to plain HTTP exactly as before. Generate a
# locally-trusted cert with ./gen-cert.sh on the host.
set -e

PORT="${PORT:-8080}"
CERT="${SSL_CERTFILE:-/certs/cert.pem}"
KEY="${SSL_KEYFILE:-/certs/key.pem}"

# Listen on IPv4 AND IPv6, not just 0.0.0.0: rootless podman's pasta forwards
# host IPv6 connections (browsers resolve "localhost" to ::1 first) into the
# container over IPv6, and an IPv4-only listener resets them. An empty host
# makes asyncio bind every family; "::" alone would be IPv6-only, since
# asyncio sets IPV6_V6ONLY.
HOST="${HOST-}"

set -- main:app --host "$HOST" --port "$PORT"

if [ -f "$CERT" ] && [ -f "$KEY" ]; then
  echo "==> TLS enabled — serving HTTPS on :$PORT (cert: $CERT)"
  set -- "$@" --ssl-certfile "$CERT" --ssl-keyfile "$KEY"
else
  echo "==> No cert found — serving plain HTTP on :$PORT"
  echo "    (run ./gen-cert.sh on the host to enable HTTPS)"
fi

exec uvicorn "$@"
