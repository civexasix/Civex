# Instalación y configuración de servidores CIVEX

## 1. Servidor web – CIVEX-WEB

**Sistema operativo:** Ubuntu Server 24.04  
**Dirección IP:** `192.168.111.46`

### 1.1. Instalación de Nginx y PHP

Se instalaron Nginx y PHP-FPM junto con las extensiones necesarias para el funcionamiento de la página web y su futura conexión con MariaDB.

```bash
sudo apt update
sudo apt install nginx php-fpm php-mysql php-cli php-curl php-mbstring php-xml php-zip -y
```

Se utiliza PHP 8.3 y su socket de comunicación con Nginx es:

```text
/run/php/php8.3-fpm.sock
```

### 1.2. Copia de la página web

Los archivos de la página web se copiaron en el directorio:

```text
/var/www/civex_web
```

Se asignaron los permisos y el propietario correspondientes:

```bash
sudo chown -R www-data:www-data /var/www/civex_web
```

La estructura principal de archivos es:

```text
/var/www/civex_web/
├── index.html
├── assets/
│   ├── navbar.js
│   ├── smooth-scroll.js
│   ├── style.css
│   └── gradient.js
└── private/
    ├── registro.html
    ├── dashboard.js
    ├── dashboard.html
    ├── dashboard.css
    ├── login.html
    ├── login.css
    └── recuperar-contraseña.html
```

### 1.3. Configuración de Nginx

Se creó el archivo de configuración:

```bash
sudo nano /etc/nginx/sites-available/civex
```

Contenido:

```nginx
server {
    listen 80;
    listen [::]:80;

    server_name _;

    root /var/www/civex_web;
    index index.html index.php;

    location / {
        try_files $uri $uri/ =404;
    }

    location ~ \.php$ {
        include snippets/fastcgi-php.conf;
        fastcgi_pass unix:/run/php/php8.3-fpm.sock;
    }

    location ~ /\.ht {
        deny all;
    }

    location = /civex.sql {
        deny all;
    }
}
```

Se habilitó el sitio:

```bash
sudo ln -s /etc/nginx/sites-available/civex /etc/nginx/sites-enabled/
```

Se eliminó la configuración predeterminada:

```bash
sudo rm /etc/nginx/sites-enabled/default
```

Se comprobó que la configuración no tuviera errores:

```bash
sudo nginx -t
```

Finalmente, se recargó Nginx:

```bash
sudo systemctl reload nginx
```

### 1.4. Comprobación del servidor web

Se comprobó el acceso desde un navegador utilizando la dirección IP:

```text
http://192.168.111.46
```

La página web carga correctamente y Nginx sirve los archivos desde `/var/www/civex_web`.

---

## 2. Servidor de base de datos – CIVEX-BDD

**Sistema operativo:** Ubuntu Server 24.04  
**Dirección IP:** `192.168.111.47`

### 2.1. Instalación de MariaDB

Se actualizó el sistema y se instaló MariaDB:

```bash
sudo apt update
sudo apt install mariadb-server mariadb-client -y
```

Se comprobó el estado del servicio:

```bash
sudo systemctl status mariadb
```

También se verificó la versión instalada desde MariaDB:

```sql
SELECT VERSION();
```

Versión comprobada: `10.11.14`.

### 2.2. Configuración de MariaDB

El archivo de configuración utilizado es:

```text
/etc/mysql/mariadb.conf.d/50-server.cnf
```

Se configuró la dirección de escucha:

```ini
bind-address = 10.10.20.10
```

Esta dirección corresponde a la interfaz privada configurada anteriormente para la comunicación interna del servidor. No debe sustituirse automáticamente por la IP de acceso `192.168.111.47` sin comprobar antes la configuración de red.

Después de modificar la configuración, se reinició MariaDB:

```bash
sudo systemctl restart mariadb
```

### 2.3. Creación e importación de la base de datos

El archivo SQL se encontraba en:

```text
/home/bdd/civex.sql
```

Se importó directamente en MariaDB mediante:

```bash
sudo mariadb civex < /home/bdd/civex.sql
```

Este comando ejecuta todas las instrucciones SQL del archivo dentro de la base de datos `civex`.

### 2.4. Comprobación de la importación

Se accedió a MariaDB:

```bash
sudo mariadb
```

Se seleccionó la base de datos:

```sql
USE civex;
```

Se comprobaron las tablas:

```sql
SHOW TABLES;
```

Para consultar la estructura de una tabla:

```sql
DESCRIBE nombre_tabla;
```

---

## 3. Estado actual y tareas pendientes

### CIVEX-WEB
- [x] Instalación de Nginx.
- [x] Instalación de PHP 8.3 y PHP-FPM.
- [x] Copia de los archivos de la página web.
- [x] Configuración del sitio en Nginx.
- [x] Acceso a la web mediante la IP del servidor.

### CIVEX-BDD
- [x] Instalación de MariaDB.
- [x] Configuración de MariaDB.
- [x] Importación del archivo `civex.sql`.
- [x] Comprobación de la existencia de las tablas.

### Próximos pasos
- [ ] Crear el usuario de MariaDB para la conexión desde CIVEX-WEB.
- [ ] Configurar y comprobar la conexión PHP-MariaDB.
- [ ] Configurar los permisos y la seguridad de la base de datos.
- [ ] Comprar el dominio definitivo de CIVEX.
- [ ] Configurar el dominio y HTTPS cuando esté disponible.

**Nota:** La zona DNS de pruebas `civex.test` se configuró en el servidor Bind9 (`192.168.111.205`), pero el dominio definitivo está pendiente de compra. Esta configuración DNS no es necesaria para acceder actualmente a la web mediante su dirección IP.
