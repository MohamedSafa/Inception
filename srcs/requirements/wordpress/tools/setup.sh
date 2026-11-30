#!/bin/sh
set -e

if [ -z "$DOMAIN_NAME" ]; then echo "Error: DOMAIN_NAME is empty"; exit 1; fi
if [ -z "$MARIADB_DATABASE" ]; then echo "Error: MARIADB_DATABASE is empty"; exit 1; fi
if [ -z "$MARIADB_USER" ]; then echo "Error: MARIADB_USER is empty"; exit 1; fi
if [ -z "$MARIADB_HOST" ]; then echo "Error: MARIADB_HOST is empty"; exit 1; fi
if [ -z "$WP_TITLE" ]; then echo "Error: WP_TITLE is empty"; exit 1; fi
if [ -z "$WP_ADMIN_USER" ]; then echo "Error: WP_ADMIN_USER is empty"; exit 1; fi
if [ -z "$WP_ADMIN_EMAIL" ]; then echo "Error: WP_ADMIN_EMAIL is empty"; exit 1; fi
if [ -z "$WP_USER" ]; then echo "Error: WP_USER is empty"; exit 1; fi
if [ -z "$WP_USER_EMAIL" ]; then echo "Error: WP_USER_EMAIL is empty"; exit 1; fi

if [ ! -s /run/secrets/db_password ]; then echo "Error: db_password is empty"; exit 1; fi
if [ ! -s /run/secrets/wp_admin_password ]; then echo "Error: wp_admin_password is empty"; exit 1; fi
if [ ! -s /run/secrets/wp_user_password ]; then echo "Error: wp_user_password is empty"; exit 1; fi

if echo "$WP_ADMIN_USER" | grep -qi admin; then
    echo "Error: WP_ADMIN_USER must not contain 'admin'"
    exit 1
fi

DB_PASS=$(cat /run/secrets/db_password)
WP_ADMIN_PASS=$(cat /run/secrets/wp_admin_password)
WP_USER_PASS=$(cat /run/secrets/wp_user_password)

cd /var/www/html

i=0
while ! mariadb-admin ping -h "$MARIADB_HOST" --silent --skip-ssl; do
    i=$((i + 1))
    if [ "$i" -ge 30 ]; then echo "Error: MariaDB not ready"; exit 1; fi
    sleep 1
done

[ -f wp-load.php ] || wp core download --allow-root

[ -f wp-config.php ] || wp config create --allow-root \
    --dbname="$MARIADB_DATABASE" --dbuser="$MARIADB_USER" \
    --dbpass="$DB_PASS" --dbhost="$MARIADB_HOST"

wp core is-installed --allow-root || wp core install --allow-root \
    --url="https://$DOMAIN_NAME" --title="$WP_TITLE" \
    --admin_user="$WP_ADMIN_USER" --admin_password="$WP_ADMIN_PASS" \
    --admin_email="$WP_ADMIN_EMAIL" --skip-email

wp user get "$WP_USER" --allow-root > /dev/null 2>&1 || wp user create --allow-root \
    "$WP_USER" "$WP_USER_EMAIL" --user_pass="$WP_USER_PASS" --role=author

chown -R nobody:nobody /var/www/html

# wp config set DB_HOST mariadn:3306 --allow-root

exec php-fpm84 -F