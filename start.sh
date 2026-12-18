#!/bin/sh
set -euo pipefail

CERT_FILE="/etc/nginx/ssl/server.crt"
KEY_FILE="/etc/nginx/ssl/server.key"

LOG_FILE=""
EXT_PORT=""
ARTEK_ARGS=""

while [ "$#" -gt 0 ]; do
    case "$1" in
        --log-file)   shift; LOG_FILE="$1" ;;
        --ext-port)   shift; EXT_PORT="$1" ;;
        --cert)       shift; CERT_FILE="$1" ;;
        --key)        shift; KEY_FILE="$1" ;;
        *)            ARTEK_ARGS="$ARTEK_ARGS $1" ;;
    esac
    shift
done

if [ -n "$EXT_PORT" ]; then
    export EXT_PORT="$EXT_PORT"
fi

if [ -n "$LOG_FILE" ]; then
    mkdir -p "$(dirname "$LOG_FILE")"
    python3 /opt/artex-killa/artex-killa.py 8080 $ARTEK_ARGS \
        2>&1 | tee -a "$LOG_FILE" &
else
    python3 /opt/artex-killa/artex-killa.py 8080 $ARTEK_ARGS &
fi

PYTHON_PID=$!

if [ -f "$CERT_FILE" ] && [ -f "$KEY_FILE" ]; then
    if [ "$CERT_FILE" != "/etc/nginx/ssl/server.crt" ] || \
       [ "$KEY_FILE"  != "/etc/nginx/ssl/server.key" ]; then

        echo "Using custom TLS cert/key: $CERT_FILE, $KEY_FILE"
        cp "$CERT_FILE" /etc/nginx/ssl/server.crt
        cp "$KEY_FILE"  /etc/nginx/ssl/server.key
    fi
fi

echo "[+] Kicking up Nginx..."
/usr/local/openresty/nginx/sbin/nginx -g 'daemon off;' &
NGINX_PID=$!

echo "[+] ARTEX Killa output begins:"
wait "$PYTHON_PID" "$NGINX_PID"
