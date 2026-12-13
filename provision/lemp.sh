#!/bin/bash
set -eu
apt-get update

# Leer el .env. Si no está, guardar las claves nuevas dentro de Debian.
if [ -f /vagrant/.env ]; then
    source /vagrant/.env
else
    if [ ! -s /root/lemp.env ]; then
        if ! command -v openssl >/dev/null 2>&1; then
            apt-get install -y openssl
        fi
        DB_CLAVE=$(openssl rand -hex 16)
        WP_CLAVE=$(openssl rand -hex 16)
        COLABORADOR_CLAVE=$(openssl rand -hex 16)
        (
            # Solo root podrá leer el archivo de claves.
            umask 077
            sed -e "s/^DB_PASS=.*/DB_PASS='$DB_CLAVE'/" \
                -e "s/^WP_PASS=.*/WP_PASS='$WP_CLAVE'/" \
                -e "s/^WP_CONTRIBUTOR_PASS=.*/WP_CONTRIBUTOR_PASS='$COLABORADOR_CLAVE'/" \
                /vagrant/.env.example > /root/lemp.env
        )
    fi
    source /root/lemp.env
fi

# Limitar los caracteres para que estos valores no rompan las consultas SQL.
if [[ ! "$DB_NAME" =~ ^[A-Za-z0-9_]+$ ||
      ! "$DB_USER" =~ ^[A-Za-z0-9_]+$ ||
      ! "$DB_PASS" =~ ^[A-Za-z0-9_]+$ ||
      "$DB_PASS" == CAMBIAR_EN_ENV_LOCAL ]]; then
    echo "Revisa DB_NAME, DB_USER y DB_PASS en .env"
    exit 1
fi

apt-get install -y nginx php-fpm mariadb-server mariadb-client
apt-get install -y php-cli php-mysql php-curl php-gd php-mbstring php-xml php-zip php-intl curl

# MariaDB: escucha solo local; el usuario solo tiene acceso a su base.
cat > /etc/mysql/mariadb.conf.d/99-lemp.cnf <<'SQLCONF'
[mysqld]
bind-address = 127.0.0.1
SQLCONF
systemctl restart mariadb
mariadb <<SQL
CREATE DATABASE IF NOT EXISTS \`$DB_NAME\` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
CREATE USER IF NOT EXISTS '$DB_USER'@'localhost' IDENTIFIED BY '$DB_PASS';
ALTER USER '$DB_USER'@'localhost' IDENTIFIED BY '$DB_PASS';
GRANT ALL PRIVILEGES ON \`$DB_NAME\`.* TO '$DB_USER'@'localhost';
SQL

# Ajustes de subida en PHP-FPM; Nginx se ajusta en https.sh.
cat > /etc/php/8.2/fpm/conf.d/99-lemp.ini <<'PHP'
post_max_size = 160M
upload_max_filesize = 128M
PHP
systemctl restart php8.2-fpm

# Sitio HTTP provisional. https.sh lo sustituye por la configuración final.
cat > /etc/nginx/sites-available/default <<'NGINX'
server {
    listen 80 default_server;
    root /var/www/html;
    index index.php index.html;
    server_name localhost;

    location / {
        try_files $uri $uri/ /index.php?$args;
    }

    location ~ \.php$ {
        include snippets/fastcgi-php.conf;
        fastcgi_pass unix:/run/php/php8.2-fpm.sock;
    }
}
NGINX
nginx -t
systemctl restart nginx
