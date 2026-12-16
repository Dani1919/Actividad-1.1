# Práctica 1.1: Instalación de la pila LAMP en AWS EC2

Despliegue de Aplicaciones Web · Curso 2026/2027

**Autor:** _tu nombre_

## 1. Arquitectura

Un único servidor (instancia EC2) con Ubuntu Server, en el que se ejecutan Apache, MySQL y PHP.

## 2. Estructura del repositorio

```
.
├── README.md
├── .gitignore
├── capturas/
├── conf/000-default.conf
├── htaccess/.htaccess
├── php/index.php
└── scripts/
    ├── .env.example
    ├── install_lamp.sh
    └── install_tools.sh
```

## 3. Creación de la instancia EC2

1. En AWS Academy, pulsar **Start Lab** y entrar en la consola.
2. **EC2 > Launch instance**.
3. AMI: Community AMI con la última versión de Ubuntu Server, 64 bits (x86).
4. Tipo de instancia: `t3.small` (2 GB de RAM).
5. Par de claves: `vockey`.
6. Grupo de seguridad, reglas de entrada:

| Tipo  | Protocolo | Puerto | Origen    |
|-------|-----------|--------|-----------|
| SSH   | TCP       | 22     | 0.0.0.0/0 |
| HTTP  | TCP       | 80     | 0.0.0.0/0 |
| HTTPS | TCP       | 443    | 0.0.0.0/0 |

> El puerto 443 queda abierto, pero en esta práctica no se configura certificado, así que se accede por HTTP.

![Instancia creada](capturas/01-instancia.png)
![Grupo de seguridad](capturas/02-puertos.png)

## 4. Dirección IP elástica

**EC2 > Elastic IPs > Allocate Elastic IP address**, y después **Actions > Associate**, eligiendo la instancia.

![IP elástica](capturas/03-ip-elastica.png)

## 5. Conexión por SSH y ejecución de los scripts

```bash
chmod 400 vockey.pem
ssh -i vockey.pem ubuntu@IP_ELASTICA
```

Ya en la instancia:

```bash
git clone URL_DEL_REPOSITORIO practica
cd practica/scripts
cp .env.example .env
nano .env               # rellenar las variables
chmod +x *.sh
sudo ./install_lamp.sh
sudo ./install_tools.sh
```

![Ejecución de los scripts](capturas/04-scripts.png)

## 6. Apache, PHP y MySQL (`install_lamp.sh`)

```bash
apt install -y apache2 mysql-server php libapache2-mod-php php-mysql
```

- **apache2**: servidor web.
- **mysql-server**: sistema gestor de bases de datos.
- **php** y **libapache2-mod-php**: intérprete de PHP y módulo para Apache.
- **php-mysql**: permite a PHP conectarse a MySQL.

El script también copia el VirtualHost (`conf/000-default.conf`), activa `mod_rewrite` y publica `index.php` con `phpinfo()`.

Comprobación:

```bash
systemctl status apache2 mysql
php -v
mysql --version
```

Y en el navegador: `http://IP_ELASTICA`

![phpinfo](capturas/05-phpinfo.png)
![Servicios activos](capturas/06-servicios.png)

## 7. phpMyAdmin

Se instala con `apt`. Las respuestas del asistente se pasan con `debconf-set-selections` para que la instalación sea desatendida. El script crea además la base de datos y el usuario definidos en `.env`.

Acceso: `http://IP_ELASTICA/phpmyadmin` con `APP_USER` y `APP_PASSWORD`.

![phpMyAdmin](capturas/07-phpmyadmin.png)

## 8. Adminer

Es un gestor de bases de datos en un único archivo PHP. Se descarga de la web oficial en `/var/www/html/adminer/index.php`.

Acceso: `http://IP_ELASTICA/adminer/` (servidor `localhost`, usuario `APP_USER`).

![Adminer](capturas/08-adminer.png)

## 9. GoAccess

Analiza el log de acceso de Apache y genera un informe HTML:

```bash
goaccess /var/log/apache2/access.log --log-format=COMBINED -o /var/www/html/stats/index.html
```

Una tarea en `/etc/cron.d/goaccess` lo regenera cada 5 minutos.

Acceso: `http://IP_ELASTICA/stats/`

![GoAccess](capturas/09-goaccess.png)

## 10. Control de acceso con .htaccess

1. `htpasswd` crea `/etc/apache2/.htpasswd`, fuera del directorio público, con la contraseña cifrada (bcrypt).
2. Se copia `.htaccess` a `/var/www/html/stats/` y `/var/www/html/awstats/`.
3. El VirtualHost tiene `AllowOverride All` para que Apache lo aplique.

```apache
AuthType Basic
AuthName "Acceso restringido"
AuthUserFile /etc/apache2/.htpasswd
Require valid-user
```

![Petición de usuario y contraseña](capturas/10-htaccess.png)

## 11. Ampliación: AWStats

Se instala con `apt`, se configura en `/etc/awstats/awstats.conf.local` y se generan páginas estáticas, sin necesidad de activar CGI. Una tarea cron las actualiza cada 5 minutos.

Acceso: `http://IP_ELASTICA/awstats/`

![AWStats](capturas/11-awstats.png)

## 12. Gestión del archivo .env

El archivo `.env` contiene las contraseñas y está en `.gitignore`. Al repositorio solo se sube `.env.example`, sin valores.
