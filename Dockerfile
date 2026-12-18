# ---------------------------------------------------------------
# Dockerfile – artex-killa + built‑in TLS gateway
# Pulls the Python source from the official repo during build.
# ---------------------------------------------------------------

FROM python:3.12-slim AS builder

RUN apt-get update && \
    apt-get install -y --no-install-recommends nginx openssl ca-certificates git && \
    rm -rf /var/lib/apt/lists/*

# Just a super quick self-signed - replace this with a legit cert for public facing deployments
RUN mkdir -p /etc/nginx/ssl && \
    openssl req -x509 -nodes -days 365 \
        -newkey rsa:2048 \
        -keyout /etc/nginx/ssl/server.key \
        -out /etc/nginx/ssl/server.crt \
        -subj "/CN=artex-killa.local"

RUN mkdir /tmp/artex && mkdir /app
RUN git clone --depth 1 https://github.com/thinkst/artex-killa.git /tmp/artex
RUN cp /tmp/artex/artex-killa.py /app/artex-killa.py

WORKDIR /app

RUN cat > /etc/nginx/conf.d/default.conf <<'EOF'
server {
    listen 443 ssl;
    server_name localhost;

    ssl_certificate     /etc/nginx/ssl/server.crt;
    ssl_certificate_key /etc/nginx/ssl/server.key;

    ssl_protocols       TLSv1.2 TLSv1.3;
    ssl_prefer_server_ciphers on;
    ssl_ciphers          HIGH:!aNULL:!MD5;

    location / {
        proxy_pass http://127.0.0.1:8080;      # our Python app
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_http_version 1.1;
        proxy_set_header Connection "";
    }
}
EOF

EXPOSE 443

ENTRYPOINT ["/bin/sh", "-c"]
CMD ["echo '[+] ARTEX Killa running...' & nginx -g 'daemon off;' & python3 /app/artex-killa.py 8080"]

# ---------------------------------------------------------------
