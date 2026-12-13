#!/bin/bash
set -eu
# Leer los mismos valores que lemp.sh.
if [ -f /vagrant/.env ]; then
    source /vagrant/.env
else
    source /root/lemp.env
fi

if [[ "$WP_PASS" == CAMBIAR_EN_ENV_LOCAL || "$WP_ADMIN" == admin ]]; then
    echo "Cambia WP_PASS y usa un administrador distinto de admin en .env"
    exit 1
fi

# Instalar WP-CLI si falta.
if ! command -v wp >/dev/null 2>&1; then
    curl -O https://raw.githubusercontent.com/wp-cli/builds/gh-pages/phar/wp-cli.phar
    php wp-cli.phar --info
    chmod +x wp-cli.phar
    mv wp-cli.phar /usr/local/bin/wp
fi

cd /var/www/html

# No volver a descargar ni instalar WordPress si ya está listo.
if [ ! -f wp-includes/version.php ]; then
    wp core download --allow-root
fi

if [ ! -f wp-config.php ]; then
    wp config create --dbname="$DB_NAME" --dbuser="$DB_USER" \
        --dbpass="$DB_PASS" --dbhost="$DB_HOST" --allow-root
fi

if ! wp core is-installed --allow-root; then
    wp core install --url="$WP_URL" --title="$WP_TITLE" \
        --admin_user="$WP_ADMIN" --admin_password="$WP_PASS" \
        --admin_email="$WP_EMAIL" --allow-root
fi

# Español y enlaces permanentes.
if ! wp language core is-installed es_ES --allow-root; then
    wp language core install es_ES --allow-root
fi
wp site switch-language es_ES --allow-root
wp rewrite structure '/%postname%/' --allow-root

# Instalar solo los plugins que falten.
if ! wp plugin is-installed wps-hide-login --allow-root; then
    wp plugin install wps-hide-login --allow-root
fi
if ! wp plugin is-installed updraftplus --allow-root; then
    wp plugin install updraftplus --allow-root
fi
wp plugin activate wps-hide-login updraftplus --allow-root

# Crear solo las cuentas que falten. El colaborador usa la clave de su .env.
if ! wp user get "$WP_EDITOR" --field=ID --allow-root >/dev/null 2>&1; then
    wp user create "$WP_EDITOR" "$WP_EDITOR_EMAIL" --role=editor --allow-root
fi
if ! wp user get "$WP_AUTHOR" --field=ID --allow-root >/dev/null 2>&1; then
    wp user create "$WP_AUTHOR" "$WP_AUTHOR_EMAIL" --role=author --allow-root
fi
if ! wp user get "$WP_CONTRIBUTOR" --field=ID --allow-root >/dev/null 2>&1; then
    if [ -z "${WP_CONTRIBUTOR_PASS:-}" ] || [ "$WP_CONTRIBUTOR_PASS" = CAMBIAR_EN_ENV_LOCAL ]; then
        echo "Pon WP_CONTRIBUTOR_PASS en el .env antes de crear el colaborador"
        exit 1
    fi
    wp user create "$WP_CONTRIBUTOR" "$WP_CONTRIBUTOR_EMAIL" --role=contributor \
        --user_pass="$WP_CONTRIBUTOR_PASS" --porcelain --allow-root >/dev/null
    echo "Cuenta de colaborador creada: $WP_CONTRIBUTOR"
fi

# Ajustar la zona horaria y activar un tema distinto al inicial.
wp option update timezone_string Europe/Madrid --allow-root
if ! wp theme is-installed twentytwentythree --allow-root; then
    wp theme install twentytwentythree --allow-root
fi
wp theme activate twentytwentythree --allow-root

# Buscar cada página o entrada por el nombre de su URL para no duplicarla.
if [ -z "$(wp post list --post_type=page --name=sobre-la-practica --format=ids --allow-root)" ]; then
    wp post create --post_type=page --post_name=sobre-la-practica --post_title='Sobre la práctica' --post_content='Instalación de WordPress con la pila LEMP.' --post_status=publish --allow-root
fi
if [ -z "$(wp post list --post_type=post --name=instalacion-lemp --format=ids --allow-root)" ]; then
    wp post create --post_name=instalacion-lemp --post_title='Instalación LEMP' --post_content='Puesta en marcha de Nginx, PHP y MariaDB.' --post_status=publish --allow-root
fi
if [ -z "$(wp post list --post_type=post --name=primer-acceso-https --format=ids --allow-root)" ]; then
    wp post create --post_name=primer-acceso-https --post_title='Primer acceso por HTTPS' --post_content='Comprobación del acceso seguro a WordPress.' --post_status=publish --allow-root
fi

# Bloquear la edición de archivos y quitar los archivos informativos.
wp config set DISALLOW_FILE_EDIT true --raw --allow-root
rm -f /var/www/html/readme.html /var/www/html/license.txt

# WordPress carga automáticamente los archivos PHP de mu-plugins, sin activarlos en el panel.
# Quitamos la versión del HTML y del RSS. En CSS y JS solo se quita si coincide con la de WordPress.
mkdir -p /var/www/html/wp-content/mu-plugins
cat > /var/www/html/wp-content/mu-plugins/ocultar-version.php <<'PHP'
<?php
remove_action( 'wp_head', 'wp_generator' );
add_filter( 'the_generator', '__return_empty_string' );

function lemp_ocultar_version_recurso( $url ) {
    global $wp_version;
    $query = wp_parse_url( $url, PHP_URL_QUERY );
    wp_parse_str( (string) $query, $parametros );
    if ( isset( $parametros['ver'] ) && $parametros['ver'] === $wp_version ) {
        return remove_query_arg( 'ver', $url );
    }
    return $url;
}

add_filter( 'style_loader_src', 'lemp_ocultar_version_recurso' );
add_filter( 'script_loader_src', 'lemp_ocultar_version_recurso' );
PHP
php -l /var/www/html/wp-content/mu-plugins/ocultar-version.php

# Limitar los intentos de inicio de sesión.
if ! wp plugin is-installed limit-login-attempts-reloaded --allow-root; then
    wp plugin install limit-login-attempts-reloaded --allow-root
fi
wp plugin activate limit-login-attempts-reloaded --allow-root

# www-data usa los archivos. wp-config.php tiene permisos más cerrados.
chown -R www-data:www-data /var/www/html
find /var/www/html -type d -exec chmod 755 {} \;
find /var/www/html -type f -exec chmod 644 {} \;
chmod 640 /var/www/html/wp-config.php
