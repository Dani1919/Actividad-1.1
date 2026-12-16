#!/bin/bash
# Instalación de phpMyAdmin, Adminer, GoAccess, AWStats y control de acceso
# Requisito: haber ejecutado antes install_lamp.sh
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export DEBIAN_FRONTEND=noninteractive

if [[ ! -f "$SCRIPT_DIR/.env" ]]; then
  echo "Falta scripts/.env (copia .env.example y rellénalo)" >&2
  exit 1
fi
source "$SCRIPT_DIR/.env"

# Paramos si alguna variable está vacía
: "${DB_NAME:?}" "${APP_USER:?}" "${APP_PASSWORD:?}"
: "${PHPMYADMIN_APP_PASSWORD:?}" "${STATS_USERNAME:?}" "${STATS_PASSWORD:?}"

# A partir de aquí mostramos las órdenes (después de leer las contraseñas)
set -x
apt update

# ---------- phpMyAdmin ----------
# Respuestas automáticas al instalador (sin mostrar contraseñas en pantalla)
set +x
debconf-set-selections <<SEL
phpmyadmin phpmyadmin/reconfigure-webserver multiselect apache2
phpmyadmin phpmyadmin/dbconfig-install boolean true
phpmyadmin phpmyadmin/mysql/app-pass password $PHPMYADMIN_APP_PASSWORD
phpmyadmin phpmyadmin/app-password-confirm password $PHPMYADMIN_APP_PASSWORD
SEL
set -x
apt install -y phpmyadmin php-mbstring php-zip php-gd php-curl

# ---------- Base de datos y usuario de la aplicación ----------
set +x
mysql <<SQL
CREATE DATABASE IF NOT EXISTS \`$DB_NAME\`;
CREATE USER IF NOT EXISTS '$APP_USER'@'localhost' IDENTIFIED BY '$APP_PASSWORD';
ALTER USER '$APP_USER'@'localhost' IDENTIFIED BY '$APP_PASSWORD';
GRANT ALL PRIVILEGES ON \`$DB_NAME\`.* TO '$APP_USER'@'localhost';
SQL
set -x

# ---------- Adminer ----------
apt install -y wget
mkdir -p /var/www/html/adminer
wget -q https://www.adminer.org/latest.php -O /var/www/html/adminer/index.php

# ---------- Usuario y contraseña para las estadísticas ----------
apt install -y apache2-utils
set +x
htpasswd -icB /etc/apache2/.htpasswd "$STATS_USERNAME" <<<"$STATS_PASSWORD"
set -x
chown root:www-data /etc/apache2/.htpasswd
chmod 640 /etc/apache2/.htpasswd

# ---------- GoAccess ----------
apt install -y goaccess cron
mkdir -p /var/www/html/stats
cp "$SCRIPT_DIR/../htaccess/.htaccess" /var/www/html/stats/.htaccess
GOACCESS_CMD="goaccess /var/log/apache2/access.log --log-format=COMBINED -o /var/www/html/stats/index.html"
$GOACCESS_CMD
# El informe se regenera cada 5 minutos
echo "*/5 * * * * root $GOACCESS_CMD" > /etc/cron.d/goaccess

# ---------- AWStats (ampliación) ----------
apt install -y awstats
cat > /etc/awstats/awstats.conf.local <<'AWS'
LogFile="/var/log/apache2/access.log"
LogFormat=1
SiteDomain="localhost"
HostAliases="localhost 127.0.0.1"
AWS
mkdir -p /var/www/html/awstats/icon
cp -R /usr/share/awstats/icon/. /var/www/html/awstats/icon/
cp "$SCRIPT_DIR/../htaccess/.htaccess" /var/www/html/awstats/.htaccess
AWSTATS_CMD="/usr/share/awstats/tools/awstats_buildstaticpages.pl -config=localhost -update -awstatsprog=/usr/lib/cgi-bin/awstats.pl -dir=/var/www/html/awstats -diricons=icon"
$AWSTATS_CMD
echo "*/5 * * * * root $AWSTATS_CMD >/dev/null" > /etc/cron.d/awstats-estaticas

systemctl restart apache2
