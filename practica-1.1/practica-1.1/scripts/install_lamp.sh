#!/bin/bash
# Instalación y configuración de la pila LAMP
set -euxo pipefail

# Directorio donde está el script, para poder ejecutarlo desde cualquier sitio
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export DEBIAN_FRONTEND=noninteractive

# Actualizamos el sistema
apt update
apt upgrade -y

# Apache, MySQL y PHP
apt install -y apache2 mysql-server php libapache2-mod-php php-mysql

# Configuración del VirtualHost
cp "$SCRIPT_DIR/../conf/000-default.conf" /etc/apache2/sites-available/000-default.conf
a2enmod rewrite

# Página de prueba de PHP
cp "$SCRIPT_DIR/../php/index.php" /var/www/html/index.php
rm -f /var/www/html/index.html
chown -R www-data:www-data /var/www/html

# Comprobamos la configuración y reiniciamos
apache2ctl configtest
systemctl enable apache2 mysql
systemctl restart apache2 mysql
