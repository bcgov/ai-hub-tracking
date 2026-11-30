#!/usr/bin/env sh
set -eu

LISTEN_ADDRESS="${PRIVOXY_LISTEN_ADDRESS:-0.0.0.0:8118}"
LOG_FILE="${PRIVOXY_LOG_FILE:-/var/log/privoxy/logfile}"
LOG_LEVEL="${PRIVOXY_LOG_LEVEL:-0}"
SOCKS_HOST="${SOCKS_HOST:-host.docker.internal}"
SOCKS_PORT="${SOCKS_PORT:-18080}"
# Privoxy defaults to 128 concurrent client connections and answers extra ones with
# "503 Too many open connections". Each HTTPS CONNECT tunnel holds a slot while the client
# keeps it pooled, and the deploy runs every tenant stack in parallel through this proxy.
MAX_CLIENT_CONNECTIONS="${PRIVOXY_MAX_CLIENT_CONNECTIONS:-512}"

mkdir -p "$(dirname "$LOG_FILE")" /etc/privoxy
: > "$LOG_FILE" || true

# Generate a minimal Privoxy config that forwards everything through the SOCKS5 proxy.
# `forward-socks5t` forces remote DNS resolution through SOCKS (critical for Private Endpoints).
cat > /etc/privoxy/config <<EOF
listen-address  $LISTEN_ADDRESS

toggle 1
enable-remote-toggle 0
enable-edit-actions 0
enable-remote-http-toggle 0

max-client-connections $MAX_CLIENT_CONNECTIONS

# Logging
logdir $(dirname "$LOG_FILE")
logfile $(basename "$LOG_FILE")
debug $LOG_LEVEL

# IMPORTANT: send all traffic via SOCKS5 with remote DNS (socks5t)
forward-socks5t / $SOCKS_HOST:$SOCKS_PORT .
EOF

exec /usr/sbin/privoxy --no-daemon /etc/privoxy/config
