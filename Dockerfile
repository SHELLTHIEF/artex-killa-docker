FROM python:3.12-slim AS builder

RUN apt-get update && \
    apt-get install -y --no-install-recommends git openssl ca-certificates && \
    rm -rf /var/lib/apt/lists/*

RUN git clone https://github.com/thinkst/artex-killa.git /opt/artex-killa
WORKDIR /opt/artex-killa

FROM openresty/openresty:alpine

COPY --from=builder /opt/artex-killa /opt/artex-killa
WORKDIR /opt/artex-killa

RUN apk add --no-cache \
        curl \
	openssl \
	python3 \
        ca-certificates && \
    rm -rf /var/cache/apk/*

RUN mkdir -p /etc/nginx/ssl && \
    openssl req -x509 -nodes -days 365 \
        -newkey rsa:2048 \
        -keyout /etc/nginx/ssl/server.key \
        -out /etc/nginx/ssl/server.crt \
        -subj "/CN=artex-killa.local"

RUN cat > /usr/local/openresty/nginx/conf/nginx.conf <<'EOF'
worker_processes 1;
error_log /dev/null crit; 

events { worker_connections 1024; }

http {
    ssl_protocols TLSv1.2 TLSv1.3;
    ssl_prefer_server_ciphers on;
    ssl_ciphers HIGH:!aNULL:!MD5;

    server {
        listen 443 ssl;
        server_name _;

        ssl_certificate     /etc/nginx/ssl/server.crt;
        ssl_certificate_key /etc/nginx/ssl/server.key;

        location / {
            proxy_set_header Host $http_host;   # forward original host header

            proxy_pass http://127.0.0.1:8080;

            sub_filter 'http://{{HOST}}' 'https://$host';
            sub_filter 'http://' 'https://';
            sub_filter_once off;

            proxy_buffering off;
        }
    }
}
EOF

RUN sed -i 's/\r$//' /usr/local/openresty/nginx/conf/nginx.conf


COPY start.sh /opt/start.sh
RUN chmod +x /opt/start.sh

EXPOSE 443
ENTRYPOINT ["/opt/start.sh"]