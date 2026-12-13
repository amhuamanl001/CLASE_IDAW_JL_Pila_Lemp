#!/bin/bash
set -eu

# Instalar OpenSSL si no está disponible en Debian.
if ! command -v openssl >/dev/null 2>&1; then
    apt-get install -y openssl
fi

# Guardar el certificado y su clave dentro de Debian. No exponer la clave privada.
mkdir -p /etc/nginx/ssl
chmod 700 /etc/nginx/ssl

if [ ! -s /etc/nginx/ssl/localhost.crt ] || [ ! -s /etc/nginx/ssl/localhost.key ]; then
    openssl req -x509 -newkey rsa:2048 -sha256 -days 365 -noenc \
        -subj '/CN=localhost' \
        -addext 'subjectAltName=DNS:localhost' \
        -keyout /etc/nginx/ssl/localhost.key \
        -out /etc/nginx/ssl/localhost.crt
fi
chmod 600 /etc/nginx/ssl/localhost.key

# El puerto 80 redirige al 8443 de Windows y conserva la ruta.
# En el puerto 443 se sirve WordPress con HTTPS y HTTP/2.
cat > /etc/nginx/sites-available/default <<'NGINX'
server {
    listen 80 default_server;
    server_name localhost;
    server_tokens off;
    return 308 https://localhost:8443$request_uri;
}

server {
    listen 443 ssl http2 default_server;
    server_name localhost;

    ssl_certificate /etc/nginx/ssl/localhost.crt;
    ssl_certificate_key /etc/nginx/ssl/localhost.key;
    ssl_protocols TLSv1.2 TLSv1.3;

    root /var/www/html;
    index index.php index.html;
    client_max_body_size 160M;
    server_tokens off;

    location / {
        try_files $uri $uri/ /index.php?$args;
    }

    location ~ \.php$ {
        include snippets/fastcgi-php.conf;
        fastcgi_pass unix:/run/php/php8.2-fpm.sock;
    }
}
NGINX

# Antes de recargar Nginx, comprobar que la configuración es válida.
nginx -t
systemctl reload nginx
