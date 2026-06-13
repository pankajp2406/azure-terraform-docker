#!/bin/bash
# ─────────────────────────────────────────────────────────────
# Generate self-signed SSL certificates for local/dev use.
# For production, replace cert.pem and key.pem with real certs
# (e.g. from Let's Encrypt / Certbot).
# ─────────────────────────────────────────────────────────────

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
CERT_FILE="$SCRIPT_DIR/cert.pem"
KEY_FILE="$SCRIPT_DIR/key.pem"

# Domains that the SAN cert will cover
DOMAINS="app1.example.com app2.example.com app3.example.com metrics.example.com localhost"

# Build the SAN list
SAN="IP:127.0.0.1,DNS:localhost"
for d in $DOMAINS; do
    SAN="$SAN,DNS:$d"
done

echo "[ssl] Generating self-signed certificate..."
echo "[ssl] SAN: $SAN"

openssl req -x509 -nodes \
    -newkey rsa:4096 \
    -keyout "$KEY_FILE" \
    -out    "$CERT_FILE" \
    -days   365 \
    -subj   "/C=US/ST=Local/L=Local/O=Dev/OU=Dev/CN=localhost" \
    -addext "subjectAltName=$SAN"

echo "[ssl] Certificate generated:"
echo "      cert: $CERT_FILE"
echo "      key:  $KEY_FILE"
openssl x509 -noout -subject -issuer -dates -in "$CERT_FILE"
