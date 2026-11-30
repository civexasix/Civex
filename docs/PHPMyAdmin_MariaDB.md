# CIVEX – Instalación y configuración de phpMyAdmin con MariaDB remota

## 1. Introducción

En esta fase del proyecto CIVEX se ha realizado la instalación y configuración de phpMyAdmin para disponer de una interfaz gráfica desde la que administrar y visualizar la base de datos del proyecto.

Inicialmente, la base de datos se encontraba instalada en un servidor Ubuntu independiente, utilizando MariaDB como sistema gestor. Su administración se realizaba principalmente desde la terminal, lo que dificultaba la consulta visual de tablas, registros, relaciones y estructuras.

Para facilitar esta administración se ha instalado phpMyAdmin en el servidor web de CIVEX, configurándolo para conectarse remotamente al servidor MariaDB.

El objetivo ha sido mantener separados el servidor web y el servidor de base de datos, permitiendo administrar la información desde un navegador sin necesidad de instalar MariaDB en el servidor web.

---

## 2. Arquitectura de la infraestructura

CIVEX utiliza dos máquinas virtuales Ubuntu independientes:

| Máquina | Dirección IP | Función |
|---|---|---|
| CIVEX-WEB | 192.168.111.46 | Servidor web y phpMyAdmin |
| CIVEX-BDD | 192.168.111.47 | Servidor de base de datos |

Además, ambas máquinas disponen de una interfaz conectada a la red privada de CIVEX:

| Máquina | Interfaz privada | Dirección IP |
|---|---|---|
| CIVEX-WEB | ens19 | 10.10.20.20 |
| CIVEX-BDD | Interfaz privada | 10.10.20.10 |

**Importante:** la conexión entre phpMyAdmin y MariaDB se realiza por la red privada `10.10.20.0/24`, no por las direcciones `192.168.111.0/24`.

La arquitectura queda organizada de la siguiente manera:

```text
                  USUARIO
                     |
                     |
              Navegador web
                     |
                     |
             192.168.111.46
                     |
              +--------------+
              |  CIVEX-WEB   |
              |              |
              |    NGINX     |
              |    PHP 8.3   |
              |   PHP-FPM    |
              |  phpMyAdmin  |
              +--------------+
                     |
                     |
          Red privada 10.10.20.0/24
                     |
              10.10.20.20
                     |
              10.10.20.10
                     |
              +--------------+
              |   CIVEX-BDD  |
              |              |
              |    Ubuntu    |
              |    MariaDB   |
              |              |
              | Base de datos|
              |    CIVEX     |
              +--------------+
```

### Funciones de cada servidor

**CIVEX-WEB (192.168.111.46)**

- Ubuntu Server.
- Nginx 1.24.0.
- PHP 8.3.6.
- PHP-FPM.
- phpMyAdmin.
- Aloja la página web de CIVEX en `/var/www/civex_web`.
- Permite acceder a phpMyAdmin desde el navegador.

**CIVEX-BDD (192.168.111.47)**

- Ubuntu Server.
- MariaDB.
- Base de datos `civex`.
- Escucha las conexiones de MariaDB en `10.10.20.10:3306`.
- Recibe conexiones remotas procedentes de CIVEX-WEB.

---

## 3. Instalación de phpMyAdmin en CIVEX-WEB

La instalación se realizó en la máquina CIVEX-WEB.

### 3.1. Comprobación de PHP y Nginx

Primero se comprobó que PHP y Nginx estuvieran instalados:

```bash
php -v
nginx -v
```

Versiones detectadas:

- PHP 8.3.6.
- Nginx 1.24.0.

También se comprobó que PHP-FPM estuviera instalado y funcionando:

```bash
systemctl status php8.3-fpm
```

Se verificó la existencia del archivo de configuración del pool:

```bash
ls /etc/php/8.3/fpm/pool.d/
```

Archivo encontrado:

```text
www.conf
```

### 3.2. Instalación de phpMyAdmin

Se actualizaron los repositorios:

```bash
sudo apt update
```

Posteriormente se instalaron phpMyAdmin y sus extensiones PHP:

```bash
sudo apt install phpmyadmin php-mbstring php-zip php-gd php-curl php-xml php-mysql -y
```

Durante la instalación apareció la selección del servidor web para su configuración automática.

Como CIVEX-WEB utiliza Nginx, no se seleccionó Apache ni Lighttpd.

También apareció un error relacionado con `dbconfig-common`:

```text
ERROR 2002 (HY000):
Can't connect to local server through socket
'/run/mysqld/mysqld.sock'
```

Este error se produjo porque el instalador intentaba conectarse a una instancia local de MariaDB/MySQL en CIVEX-WEB.

Como la base de datos está instalada en CIVEX-BDD y no se quería instalar otra instancia local, se seleccionó la opción:

```text
Ignorar
```

De esta forma se permitió finalizar la instalación y se realizó posteriormente la configuración manual de la conexión remota.

### 3.3. Comprobación de la instalación

Se comprobó que phpMyAdmin estaba instalado:

```bash
ls /usr/share/phpmyadmin
```

Se localizaron los archivos de configuración en:

```text
/etc/phpmyadmin/
```

El archivo principal es:

```text
/etc/phpmyadmin/config.inc.php
```

---

## 4. Configuración de Nginx para phpMyAdmin

Como CIVEX-WEB utiliza Nginx, fue necesario configurar manualmente el acceso a phpMyAdmin.

### 4.1. Configuración existente

El sitio de CIVEX estaba habilitado mediante:

```text
/etc/nginx/sites-available/civex
```

Enlaces activos:

```text
/etc/nginx/sites-enabled/civex
```

La configuración original utilizaba:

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

### 4.2. Configuración final de Nginx

Se añadió la configuración necesaria para servir phpMyAdmin desde la ruta `/phpmyadmin`.

El archivo quedó configurado de la siguiente manera:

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

    location /phpmyadmin {
        alias /usr/share/phpmyadmin/;
        index index.php;
        try_files $uri $uri/ /phpmyadmin/index.php?$query_string;
    }

    location ~ ^/phpmyadmin/(.+\.php)$ {
        alias /usr/share/phpmyadmin/$1;
        fastcgi_pass unix:/run/php/php8.3-fpm.sock;
        fastcgi_index index.php;
        include fastcgi_params;
        fastcgi_param SCRIPT_FILENAME /usr/share/phpmyadmin/$1;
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

### 4.3. Explicación de los cambios

**Ruta `/phpmyadmin`:**

Permite acceder a phpMyAdmin desde el navegador.

```nginx
location /phpmyadmin {
    alias /usr/share/phpmyadmin/;
    index index.php;
    try_files $uri $uri/ /phpmyadmin/index.php?$query_string;
}
```

- `location`: identifica las peticiones dirigidas a phpMyAdmin.
- `alias`: indica dónde están almacenados físicamente sus archivos.
- `index`: establece `index.php` como archivo principal.
- `try_files`: comprueba los recursos solicitados y permite dirigir las peticiones al archivo principal.

**Ejecución de PHP:**

```nginx
location ~ ^/phpmyadmin/(.+\.php)$ {
    alias /usr/share/phpmyadmin/$1;
    fastcgi_pass unix:/run/php/php8.3-fpm.sock;
    fastcgi_index index.php;
    include fastcgi_params;
    fastcgi_param SCRIPT_FILENAME /usr/share/phpmyadmin/$1;
}
```

Este bloque permite que Nginx procese los archivos PHP de phpMyAdmin mediante PHP-FPM.

Se mantiene también el bloque PHP original de CIVEX para no afectar a la ejecución PHP de la página web.

### 4.4. Validación y recarga

Se comprobó la sintaxis de Nginx:

```bash
sudo nginx -t
```

Resultado esperado:

```text
nginx: the configuration file /etc/nginx/nginx.conf syntax is ok
nginx: configuration file /etc/nginx/nginx.conf test is successful
```

Posteriormente se recargó el servicio:

```bash
sudo systemctl reload nginx
```

### 4.5. Comprobación del servicio

Durante las pruebas se comprobó que Nginx estaba funcionando:

```bash
sudo systemctl status nginx --no-pager -l
```

También se verificó que escuchaba en el puerto 80:

```bash
sudo ss -tlnp | grep nginx
```

Y que respondía localmente:

```bash
curl -I http://127.0.0.1
```

Se obtuvo:

```text
HTTP/1.1 200 OK
Server: nginx/1.24.0 (Ubuntu)
```

Se comprobó también la dirección IP del servidor:

```bash
ip -br addr
```

Resultado relevante:

```text
ens18  UP  192.168.111.46/24
ens19  UP  10.10.20.20/24
```

La comprobación de UFW indicó:

```text
Status: inactive
```

Por tanto, el cortafuegos UFW no estaba bloqueando el acceso.

Durante las pruebas se detectó que Brave no permitía acceder correctamente a la web, mientras que Google Chrome sí funcionaba. Finalmente se confirmó que el problema estaba relacionado con Brave y no con Nginx ni con la configuración de CIVEX.

---

## 5. Preparación de MariaDB para conexiones remotas

Una vez que phpMyAdmin funcionaba correctamente en CIVEX-WEB, se preparó MariaDB en CIVEX-BDD para aceptar conexiones desde el servidor web.

### 5.1. Comprobación del servicio

En CIVEX-BDD se ejecutó:

```bash
sudo systemctl status mariadb
```

Resultado:

```text
active (running)
```

Esto confirmó que MariaDB estaba funcionando correctamente.

### 5.2. Comprobación del puerto de escucha

Se comprobó dónde estaba escuchando MariaDB:

```bash
sudo ss -tlnp | grep 3306
```

Resultado:

```text
LISTEN 0 80 10.10.20.10:3306 0.0.0.0:*
users:(("mariadb",pid=19673,fd=21))
```

Esto confirmó que MariaDB estaba escuchando en la interfaz privada de CIVEX-BDD:

```text
10.10.20.10:3306
```

No fue necesario modificar la dirección de escucha de MariaDB, ya que estaba correctamente configurada para la red privada.

### 5.3. Comprobación de conectividad entre servidores

Desde CIVEX-WEB se comprobó la conectividad hacia MariaDB:

```bash
nc -zv 10.10.20.10 3306
```

El resultado fue satisfactorio:

```text
Connection to 10.10.20.10 3306 port [tcp/mysql] succeeded!
```

Esto confirmó que CIVEX-WEB podía alcanzar el puerto 3306 de CIVEX-BDD.

---

## 6. Creación del usuario remoto de administración

Para evitar utilizar el usuario `root` de MariaDB desde phpMyAdmin, se creó un usuario específico para la administración de CIVEX.

### 6.1. Acceso a MariaDB

En CIVEX-BDD:

```bash
sudo mariadb
```

### 6.2. Comprobación de bases de datos

Se consultaron las bases de datos existentes:

```sql
SHOW DATABASES;
```

Se identificó la base de datos del proyecto:

```text
civex
```

### 6.3. Creación del usuario

Se creó el usuario:

```sql
CREATE USER 'civex_admin'@'10.10.20.20'
IDENTIFIED BY 'TU_CONTRASEÑA_SEGURA';
```

La dirección `10.10.20.20` limita el origen de las conexiones permitidas a CIVEX-WEB.

La contraseña real debe mantenerse privada y no debe incluirse en el repositorio de GitHub.

### 6.4. Asignación de permisos

Se concedieron permisos completos sobre la base de datos CIVEX:

```sql
GRANT ALL PRIVILEGES ON civex.*
TO 'civex_admin'@'10.10.20.20';
```

Estos permisos permiten:

- Consultar tablas y registros.
- Insertar nuevos datos.
- Modificar registros existentes.
- Eliminar registros.
- Crear y modificar tablas.
- Ejecutar consultas SQL.
- Administrar la estructura de la base de datos CIVEX.

Los permisos están limitados a:

```text
civex.*
```

Por tanto, no se han concedido permisos globales sobre el resto de bases de datos del servidor.

### 6.5. Comprobación de permisos

Se verificaron los permisos asignados:

```sql
SHOW GRANTS FOR 'civex_admin'@'10.10.20.20';
```

Con esto se confirmó la configuración del usuario remoto.

---

## 7. Configuración de phpMyAdmin para conectarse a CIVEX-BDD

Una vez preparado MariaDB, se configuró phpMyAdmin para utilizar el servidor remoto.

### 7.1. Localización de la configuración

En CIVEX-WEB se comprobó el contenido del directorio:

```bash
ls -la /etc/phpmyadmin/
```

Se localizó el archivo principal:

```text
/etc/phpmyadmin/config.inc.php
```

También se comprobó que existía el directorio:

```text
/etc/phpmyadmin/conf.d/
```

### 7.2. Configuración del servidor remoto

Se creó un archivo independiente para la configuración de CIVEX:

```bash
sudo nano /etc/phpmyadmin/conf.d/99-civex-server.php
```

Contenido:

```php
<?php

$i = 1;

$cfg['Servers'][$i]['host'] = '10.10.20.10';
$cfg['Servers'][$i]['port'] = '3306';
$cfg['Servers'][$i]['connect_type'] = 'tcp';
$cfg['Servers'][$i]['auth_type'] = 'cookie';
```

### 7.3. Explicación de los parámetros

| Parámetro | Función |
|---|---|
| `$i = 1` | Identifica el primer servidor configurado |
| `host` | Dirección IP del servidor MariaDB |
| `port` | Puerto de conexión de MariaDB |
| `connect_type` | Establece una conexión TCP |
| `auth_type` | Utiliza autenticación mediante formulario de inicio de sesión |

La autenticación mediante `cookie` permite introducir el usuario y la contraseña desde la interfaz web, sin almacenar las credenciales de acceso en este archivo.

### 7.4. Validación de PHP

Se comprobó que el archivo no tuviera errores de sintaxis:

```bash
sudo php -l /etc/phpmyadmin/conf.d/99-civex-server.php
```

Resultado:

```text
No syntax errors detected
```

---

## 8. Acceso a phpMyAdmin

Una vez finalizada la configuración, se accedió desde un navegador utilizando la dirección:

```text
http://192.168.111.46/phpmyadmin
```

En el formulario de inicio de sesión se utilizaron las siguientes credenciales:

| Campo | Valor |
|---|---|
| Usuario | civex_admin |
| Contraseña | La establecida al crear el usuario |
| Servidor MariaDB | 10.10.20.10 |
| Puerto | 3306 |

La autenticación se realizó correctamente.

Se consiguió acceder a la base de datos `civex` desde phpMyAdmin, aunque MariaDB se encuentra instalada en una máquina virtual diferente.

---

## 9. Resultado final

La instalación y configuración han finalizado correctamente.

Actualmente CIVEX dispone de:

- Un servidor web independiente con Nginx.
- PHP 8.3 y PHP-FPM funcionando.
- phpMyAdmin instalado y accesible desde el navegador.
- Un servidor MariaDB independiente.
- Conectividad entre ambas máquinas mediante la red privada.
- Un usuario remoto específico para administrar CIVEX.
- Permisos limitados a la base de datos del proyecto.
- Acceso gráfico a las tablas, registros, estructura y consultas SQL.

### Direcciones de acceso

**Página web CIVEX:**

```text
http://192.168.111.46/
```

**Administrador phpMyAdmin:**

```text
http://192.168.111.46/phpmyadmin
```

### Resumen de las direcciones de red

| Elemento | Dirección |
|---|---|
| CIVEX-WEB (red de acceso) | 192.168.111.46 |
| CIVEX-BDD (red de acceso) | 192.168.111.47 |
| CIVEX-WEB (red privada) | 10.10.20.20 |
| CIVEX-BDD (red privada) | 10.10.20.10 |
| MariaDB | 10.10.20.10:3306 |
| Usuario remoto | civex_admin |
| Base de datos | civex |

---

## 10. Seguridad y consideraciones futuras

Aunque la conexión funciona correctamente, hay varios aspectos que deben tenerse en cuenta para el desarrollo posterior de CIVEX.

1. **Protección de phpMyAdmin:** actualmente está accesible desde la red de acceso de CIVEX-WEB. Conviene restringir su acceso a las máquinas o redes autorizadas.

2. **Credenciales:** no se deben subir contraseñas de MariaDB a GitHub ni almacenarlas en archivos públicos del proyecto.

3. **Usuario de administración:** `civex_admin` está pensado para administrar la base de datos desde phpMyAdmin. Para la aplicación web será preferible crear otro usuario con permisos limitados a las operaciones que necesite.

4. **Conexión web-BDD:** la futura aplicación CIVEX deberá conectarse a MariaDB mediante la dirección privada `10.10.20.10`, puerto `3306`.

5. **Copias de seguridad:** se recomienda establecer un procedimiento periódico de exportación de la base de datos.

6. **HTTPS:** cuando se prepare el acceso definitivo, conviene configurar HTTPS para proteger las comunicaciones del panel de administración.

7. **Red privada:** se debe mantener la comunicación entre CIVEX-WEB y CIVEX-BDD por la red `10.10.20.0/24`, evitando exponer innecesariamente el puerto 3306 a otras redes.

---

## 11. Próximas fases del proyecto

Con phpMyAdmin ya operativo, las siguientes tareas previstas para CIVEX son:

- Revisar visualmente todas las tablas y relaciones de la base de datos.
- Comprobar los datos de prueba y su coherencia.
- Preparar la conexión entre la aplicación web y MariaDB.
- Crear un usuario específico para la aplicación.
- Implementar las consultas necesarias para mostrar los datos en la web.
- Integrar posteriormente las funcionalidades de gestión de máquinas, usuarios e incidencias.

**Estado de esta fase: COMPLETADA.**

La administración gráfica de la base de datos CIVEX ya está disponible mediante phpMyAdmin, instalado en CIVEX-WEB y conectado remotamente a MariaDB en CIVEX-BDD.
