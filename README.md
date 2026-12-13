# Instalación de WordPress con Vagrant en una pila LEMP

## Datos de la práctica

- **Nombre y apellidos:** Alexander Manuel Huaman Linares
- **Grupo:** ASIR 2
- **Fecha:** 13/12/2026
- **Módulo:** Implantación de Aplicaciones Web

## Introducción

Monté WordPress en una máquina Debian 12 con Vagrant y VirtualBox. Nginx recibe las peticiones, PHP-FPM ejecuta el código PHP y MariaDB guarda los datos de WordPress. Probé la web desde Windows por HTTPS y verifiqué que la base de datos solo escuchaba dentro de Debian.

## Índice

1. [Preparación del proyecto](#preparacion)
2. [Variables del proyecto](#variables)
3. [Máquina virtual](#vagrant)
4. [Pila LEMP](#lemp)
5. [Configuración de WordPress](#wordpress)
6. [HTTPS en Nginx](#https)
7. [Comprobaciones de la máquina](#arranque)
8. [Comprobaciones en WordPress](#pruebas-web)
9. [Auditoría y refuerzo](#auditoria)
10. [Rol de colaborador y subida de archivos](#pruebas-finales)
11. [Prueba desde un clon nuevo](#clon)

- [Incidencias](#incidencias)
- [Archivos de la entrega](#entrega)
- [Fuentes de consulta](#fuentes)

---

<a id="preparacion"></a>
## 1. Preparación del proyecto

Se desea desplegar el CMS WordPress en una única máquina con una pila LEMP (Nginx, PHP-FPM y MariaDB), igual que en la práctica guiada de clase, pero esta vez sin hacer nada a mano: todo el despliegue se hará con un vagrant up. Además, la web se servirá por HTTPS, se reforzará su seguridad y se auditará con WPScan.

### 1.1. Comprobación de las herramientas

![Versiones de Vagrant y VirtualBox](./images/foto1.png)

Antes de arrancar la máquina comprobé desde Windows las versiones de Vagrant y VirtualBox.

| Herramienta | Versión |
| --- | --- |
| Vagrant | 2.4.9 |
| VirtualBox | 7.2.4 |
| Sistema de la máquina virtual | Debian 12 |

### 1.2. Archivos del proyecto

El Vagrantfile está en la raíz. Los scripts, las capturas y el vídeo van en carpetas separadas.

```text
.
├── Vagrantfile
├── .env.example
├── .gitattributes
├── README.md
├── provision/
│   ├── lemp.sh
│   ├── wordpress.sh
│   └── https.sh
├── images/
│   └── foto1.png … foto28.png
└── screencast/
    └── video.mp4
```

---

<a id="variables"></a>
## 2. Variables del proyecto

Todas las variables (usuarios, contraseñas, nombre del sitio...) irán en un fichero .env. En el repositorio se subirá un .env.example con valores de ejemplo, nunca contraseñas reales

[`.env.example`](./.env.example) contiene los nombres de usuario, la dirección del sitio y valores de ejemplo. El `.env` de mis pruebas no se sube porque contiene contraseñas.

El enunciado pide que el proyecto arranque desde un clon nuevo sin crear un `.env` a mano. Para eso, si no encuentra ese archivo, `lemp.sh` usa la plantilla y guarda las claves de la base de datos, el administrador y el colaborador en `/root/lemp.env`, dentro de Debian. `wordpress.sh` lee las claves del mismo sitio. La prueba está en el [apartado 11](#clon).

---

<a id="vagrant"></a>
## 3. Máquina virtual

Con respecto a la infraestructura:
- Una máquina Debian 12 desplegada con Vagrant (box debian/bookworm64) + VirtualBox, con nombre lempTuNombre.
- Puertos mapeados: el 8080 del anfitrión al 80 de la máquina y el 8443 al 443.

### 3.1. Configuración de la máquina

El [`Vagrantfile`](./Vagrantfile) define la máquina y los puertos que utilicé desde Windows.

| Característica | Valor |
| --- | --- |
| Nombre de la máquina | `lempAlexander` |
| Box de Debian 12 | `debian/bookworm64` |
| Memoria | 2048 MB |
| HTTP | `localhost:8080` → puerto `80` de Debian |
| HTTPS | `localhost:8443` → puerto `443` de Debian |

### 3.2. Orden de los scripts

Primero se instala la pila LEMP. Después se prepara WordPress y al final se configura HTTPS.

---

<a id="lemp"></a>
## 4. Pila LEMP

Con respecto a los servicios a desplegar:

**1. Pila LEMP aprovisionada con un script (provision/lemp.sh):**

- Nginx, PHP-FPM con las extensiones que necesita WordPress y MariaDB.
- Base de datos wordpress y un usuario con permisos solo sobre ella.
- MariaDB solo accesible desde la propia máquina.
- Tamaño de subida de ficheros de al menos 64 MB en PHP y en Nginx.

[`lemp.sh`](./provision/lemp.sh) instala Nginx, PHP-FPM, las extensiones que necesita WordPress y MariaDB. Después crea la base `wordpress` y da al usuario de WordPress permisos solo sobre esa base. MariaDB escucha en `127.0.0.1`, así que no recibe conexiones desde fuera de Debian.

El script configura en PHP un máximo de 128 MB por archivo y 160 MB por petición, e inicia Nginx con un sitio HTTP provisional.

---

<a id="wordpress"></a>
## 5. Configuración de WordPress

**2. WordPress instalado y configurado con WP-CLI (provision/wordpress.sh):**

- Instalación completa con WP-CLI, sin pasar por el asistente del navegador.
- WordPress en español, con tu nombre en el título del sitio y la zona horaria Europe/Madrid.
- Enlaces permanentes con el nombre de la entrada.
- Un tema distinto del que trae por defecto y al menos dos plugins instalados y activados.
- El usuario administrador no puede llamarse admin.
- Tres usuarios más, con los roles de editor, autor y colaborador.
- Al menos una página y dos entradas creadas desde el script.
- Propietario y permisos correctos: carpetas 755, ficheros 644 y wp-config.php 640.

### 5.1. Instalación con WP-CLI

[`wordpress.sh`](./provision/wordpress.sh) usa WP-CLI para instalar WordPress desde la terminal, sin pasar por el asistente del navegador. Después activa el español, aplica la zona horaria de Madrid y hace que la URL de cada entrada lleve su nombre.

### 5.2. Tema, usuarios y contenido

Usé Twenty Twenty-Three como tema y activé UpdraftPlus y WPS Hide Login. El administrador es `alexander_wp`; las otras tres cuentas tienen los roles de editor, autor y colaborador. El script también crea «Sobre la práctica» y dos entradas: «Instalación LEMP» y «Primer acceso por HTTPS». Si se vuelve a ejecutar, no duplica las cuentas ni el contenido.

### 5.3. Permisos

Los archivos pertenecen a `www-data`, el usuario con el que funciona WordPress. El script asigna 755 a las carpetas y 644 a los archivos. `wp-config.php` se queda en 640 porque contiene los datos de conexión a la base de datos.

---

<a id="https"></a>
## 6. HTTPS en Nginx

**3. HTTPS en Nginx (provision/https.sh):**

- Certificado autofirmado generado en el script, válido para localhost (con nombre alternativo, SAN).
- WordPress servido por HTTPS en https://localhost:8443.
- Cualquier petición por HTTP redirige a HTTPS (cuidado con los puertos mapeados).
- HTTP/2 activado.
- WordPress configurado para trabajar con HTTPS: enlaces, imágenes y panel de administración sin contenido mixto.

[`https.sh`](./provision/https.sh) genera el certificado autofirmado para `localhost` si todavía no existe el par de certificado y clave. `localhost` aparece como nombre alternativo (SAN) y la clave privada no sale de Debian.

Con la configuración final, `http://localhost:8080/` redirige a HTTPS en el puerto 8443 sin perder la ruta. Nginx usa HTTP/2, pasa los archivos PHP a PHP-FPM y acepta hasta 160 MB por petición. Antes de aplicar estos cambios, el script comprueba la configuración de Nginx.

---

<a id="arranque"></a>
## 7. Comprobaciones de la máquina

### 7.1. Arranque y nombre de la máquina

![Estado de la máquina en Vagrant](./images/foto2.png)

Tras el arranque, Vagrant mostraba la máquina en estado `running`.

![Nombre de la máquina dentro de Debian](./images/foto3.png)

Desde la sesión SSH, el nombre de la máquina era `lempAlexander`.

### 7.2. Servicios y puertos

![Estado de Nginx, PHP-FPM y MariaDB](./images/foto4.png)

En Debian, los tres servicios aparecían activos: Nginx, PHP-FPM y MariaDB.

![Puertos en escucha dentro de Debian](./images/foto5.png)

Nginx escuchaba en los puertos 80 y 443. MariaDB solo escuchaba en `127.0.0.1:3306`, no en una dirección accesible desde fuera de Debian.

### 7.3. Configuración de Nginx y límites de subida

![Validación de la configuración de Nginx](./images/foto6.png)

Revisé que la configuración de Nginx no tuviera errores.

![Límites de PHP-FPM antes del ajuste de Nginx](./images/foto7.png)

La primera captura muestra los límites de PHP-FPM: 128 MB por archivo y 160 MB por petición. Todavía no figuraba el límite de Nginx; en el script final quedó en 160 MB. La figura 24 muestra la prueba real con un JPG de 3,56 MB.

---

<a id="pruebas-web"></a>
## 8. Comprobaciones en WordPress

### 8.1. Acceso por HTTPS

![Portada abierta en el puerto HTTPS 8443](./images/foto8.png)

En la captura se ve la portada de WordPress en `https://localhost:8443/`, desde Windows.

![Detalles del certificado autofirmado](./images/foto9.png)

El certificado muestra `localhost` en el campo de nombre alternativo (SAN). El navegador dio un aviso porque el certificado es autofirmado.

![Entrada con imagen cargada por HTTPS y HTTP/2](./images/foto10.png)

En la pestaña Red vi que la entrada de prueba y su imagen se cargaban por HTTPS y con HTTP/2. En las peticiones visibles de esa entrada no aparecían recursos cargados por HTTP.

### 8.2. Ajustes y contenido de WordPress

![Entrada y enlace permanente en WordPress](./images/foto11.png)

La dirección de «Instalación LEMP» termina en `/instalacion-lemp/`. En la misma captura se ven el título «WordPress de Alexander» y el enlace a «Sobre la práctica».

![Zona horaria en los ajustes de WordPress](./images/foto12.png)

En los ajustes generales quedó seleccionada la zona horaria de Madrid.

![Tema activo en el panel de WordPress](./images/foto13.png)

En el panel de temas se veía Twenty Twenty-Three como tema activo, en lugar de Ipsum.

![Usuarios, plugins y URL en WP-CLI](./images/foto14.png)

WP-CLI mostraba las cuatro cuentas, los plugins UpdraftPlus y WPS Hide Login activos y `https://localhost:8443` como URL del sitio.

---

<a id="auditoria"></a>
## 9. Auditoría y refuerzo

**4. Seguridad y auditoría:**

- Pasar WPScan contra tu WordPress antes de reforzarlo y guardar el resultado.
- Reforzar la instalación, como mínimo: prohibir la edición de temas y plugins desde el panel, ocultar la versión de Nginx y de WordPress, eliminar los ficheros que dan información innecesaria (readme.html, license.txt...) y limitar los intentos de inicio de sesión (con un plugin o con fail2ban).
- Volver a pasar WPScan después del refuerzo.
- Incluir en el documento técnico un informe de auditoría con una tabla: hallazgo, riesgo, medida aplicada y resultado después.

### 9.1. Primera comprobación con WPScan

![Versión de WPScan y certificado incorporado en Debian](./images/foto15.png)

Usé WPScan 3.8.28 en Debian. Antes de pasar la prueba añadí el certificado público de `localhost` para que WPScan pudiera abrir la web por HTTPS.

![WPScan antes de aplicar el refuerzo](./images/foto16.png)

En el primer escaneo, WPScan encontró `readme.html` accesible e identificó WordPress 7.2 mediante el generador del RSS. También señaló XML-RPC y sugirió que WP-Cron externo estaba activo.

### 9.2. Cambios de seguridad

![Comprobación de DISALLOW_FILE_EDIT en WP-CLI](./images/foto17.png)

En la terminal, WP-CLI confirmó que `DISALLOW_FILE_EDIT` tenía el valor `true`.

El refuerzo consistió en quitar `readme.html` y `license.txt`, bloquear la edición de archivos en el panel y ocultar la versión de Nginx. WordPress carga `ocultar-version.php` al arrancar: quita la versión del HTML y del RSS, y solo elimina `ver` de un recurso si coincide con la versión de WordPress. Para los intentos de inicio de sesión usé Limit Login Attempts Reloaded.

![Menú Herramientas sin editores de archivos](./images/foto18.png)

En la sesión de administrador, el menú **Herramientas** ya no mostraba los editores de archivos. El editor visual del sitio es distinto y no se desactiva con ese ajuste.

![Los dos archivos informativos muestran un 404](./images/foto19.png)

Al abrir `readme.html` y `license.txt` desde el navegador, WordPress mostró un 404 en ambos casos.

![Respuestas de Nginx sin número de versión](./images/foto20.png)

Después de recargar sin caché, la cabecera `Server` mostraba `nginx` sin número de versión. En el código fuente de la portada tampoco encontré la etiqueta `generator`.

![Configuración del límite de intentos](./images/foto21.png)

El limitador estaba en modo local. Su configuración muestra un bloqueo de 20 minutos para una IP después de 4 intentos fallidos.

### 9.3. Segunda comprobación y resultados

![WPScan después de aplicar el refuerzo](./images/foto22.png)

En el segundo escaneo, WPScan ya no encontró la versión de WordPress ni señaló `readme.html`. Volvió a mencionar XML-RPC y avisó de que WP-Cron podía seguir accesible. También señaló la carpeta `mu-plugins`, donde está `ocultar-version.php`. Como no usé un token de WPScan, el informe no muestra datos de vulnerabilidades.

| Hallazgo | Riesgo | Medida aplicada | Resultado después |
| --- | --- | --- | --- |
| `readme.html` accesible | Cualquiera podía ver información de la instalación. | Eliminé `readme.html` y `license.txt`. | Las dos direcciones daban 404 y WPScan dejó de señalar `readme.html`. |
| Versión de WordPress en el RSS | Se podía saber qué versión estaba instalada. | `ocultar-version.php` quita la versión del RSS. | WPScan no encontró la versión. |
| Versión de Nginx en la cabecera | El servidor mostraba su número de versión. | Usé `server_tokens off`. | Al recargar sin caché, la cabecera solo mostraba `nginx`. |
| Editor de archivos en el panel | Si alguien entra como administrador, podría cambiar código desde el panel. | Desactivé el editor con `DISALLOW_FILE_EDIT`. | El valor era `true` y el editor ya no salía en Herramientas. |
| Intentos de inicio de sesión | Sin límite se pueden probar muchas contraseñas seguidas. | Activé Limit Login Attempts Reloaded. | El plugin mostraba un bloqueo de 20 minutos tras 4 fallos. |
| Avisos sobre XML-RPC y WP-Cron | Son puntos de acceso que el escáner señaló; eso no demuestra un fallo de seguridad. | No cambié estos ajustes. | Los avisos volvieron a salir. |

---

<a id="pruebas-finales"></a>
## 10. Rol de colaborador y subida de archivos

### 10.1. Prueba del colaborador

![Entrada pendiente de revisión creada por el colaborador](./images/foto23.png)

Entré con `colaborador_wp` y envié «Prueba de colaborador» a revisión. Volví a la lista y vi que ponía **Pendiente**. La entrada no quedó publicada.

### 10.2. Subida de una imagen de más de 2 MB

![Tamaño original en Windows y copia reducida en WordPress](./images/foto24.png)

Entré como administrador y subí un JPG de **3,56 MB**. WordPress lo guardó en la biblioteca y creó una copia de **610 KB**. En los detalles se seguía viendo el enlace al archivo original.

---

<a id="clon"></a>
## 11. Prueba desde un clon nuevo

El enunciado pide clonar el repositorio y arrancar la máquina con `vagrant up`, sin configurar nada a mano.

### 11.1. Clonar el repositorio

![Clonación del repositorio desde GitHub](./images/foto25.png)

Cloné el repositorio de GitHub dentro de `Tarea_pila_lemp_ap11`. Git descargó el proyecto y creó la subcarpeta `CLASE_IDAW_JL_Pila_Lemp`.

### 11.2. Revisar los archivos del clon

![Archivos del clon y saltos de línea en LF](./images/foto26.png)

Antes de arrancar la máquina, revisé los archivos con `ls -a`. Estaban el `Vagrantfile`, `.env.example` y `.gitattributes`, pero no había un `.env`. Con `git ls-files --eol` vi `w/lf` en la plantilla, el Vagrantfile y los tres scripts: Git conservó los saltos de línea de Linux.

### 11.3. Arrancar la máquina

![Final de vagrant up y prueba correcta de Nginx](./images/foto27.png)

Ejecuté `vagrant up` desde la carpeta del clon, sin crear un `.env` ni editar archivos. Vagrant terminó de ejecutar los scripts y la última prueba de Nginx confirmó que la configuración era correcta.

### 11.4. Abrir WordPress desde Windows

![Portada de WordPress en el puerto 8443](./images/foto28.png)

Desde Windows entré en `https://localhost:8443/`. Cargó «WordPress de Alexander» con las entradas «Primer acceso por HTTPS» e «Instalación LEMP». Así vi que el sitio arrancó desde el clon sin configurar nada a mano.

---

<a id="incidencias"></a>
## Incidencias

- **Saltos de línea en el primer clon.** La máquina arrancó y se creó el archivo de claves, pero los tres servicios seguían inactivos. Git había cambiado `.env.example` a saltos de línea de Windows (`CRLF`). Al leer la plantilla, el script se encontraba con un carácter extra al final de datos como el nombre de la base y se paraba antes de instalar los servicios. Añadimos `.gitattributes` para que Git mantenga `LF` en `.env.example`, el Vagrantfile y los scripts, también al clonar desde Windows. Volví a clonar el repositorio sin crear un `.env`: esta vez `vagrant up` terminó y pude abrir WordPress.
- **Valores de `.env`.** La máquina arrancó, pero el primer script paró porque los datos de MariaDB no estaban completos. Corregí el archivo y repetí la instalación en la misma máquina.
- **Descarga en español.** WP-CLI no encontró el paquete `es_ES`. Descargué WordPress sin indicar el idioma y activé la traducción después. El panel quedó en español.
- **Contact Form 7.** Pedía PHP 8.3 y en Debian tenía PHP 8.2. Lo cambié por UpdraftPlus, que quedó activo al repetir la instalación.
- **Permisos de `wp-config.php`.** El usuario `vagrant` no podía escribir en el archivo. Al ejecutar WP-CLI como `www-data`, pude cambiar el ajuste del editor y la consulta devolvió `true`.
- **Caché del navegador.** Algunas peticiones antiguas todavía mostraban la versión de Nginx. Vacié la lista de Red y recargué sin caché; las respuestas nuevas solo mostraban `nginx`.

---

<a id="entrega"></a>
## Archivos de la entrega

- [`README.md`](./README.md): configuración, comprobaciones y auditoría.
- [`Vagrantfile`](./Vagrantfile), [`.env.example`](./.env.example) y scripts de [`provision/`](./provision/).
- [Capturas de las pruebas](./images/).

**Screencast:** [Ver o descargar la grabación](./screencast/video.mp4).

---

<a id="fuentes"></a>
## Fuentes de consulta

| Fuente                                                                                                                                                                                                                                                                                                                                 | Para qué la usé                                                                                                                                                                                                                                             |
| -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| PDF de clase *IAW - LEMP Stack*                                                                                                                                                                                                                                                                                                        | Instalación de Nginx, PHP-FPM y MariaDB.                                                                                                                                                                                                                    |
| PDF de clase *UD3 Gestores de contenidos*                                                                                                                                                                                                                                                                                              | Instalación con WP-CLI, permisos, seguridad y uso de WPScan.                                                                                                                                                                                                |
| [Práctica de despliegue de SGBD](https://github.com/amhuamanl001/Clase_IDAW_JoseLuis/blob/main/tarea_2_2/README.md)                                                                                                                                                                                                                    | Configurar MariaDB para que solo escuche dentro de la máquina.                                                                                                                                                                                              |
| [Pila LAMP de dos niveles](https://github.com/amhuamanl001/CLASE_IDAW_JL_ASIR_Pila_Lamp_Dos_Niveles/blob/main/Vagrantfile) y [Balanceador Apache](https://github.com/amhuamanl001/CLASE_IDAW_JL_ASIR_Balanceador_Apache/blob/main/Vagrantfile)                                                                                         | Estructura del Vagrantfile y puertos de acceso desde Windows.                                                                                                                                                                                               |
| [Práctica de PrestaShop](https://github.com/amhuamanl001/CLASE_IDAW_JL_ASIR_Prestashop/blob/main/scripts/install_lamp.sh)                                                                                                                                                                                                              | Uso de `.env` y configuración de la base de datos.                                                                                                                                                                                                          |
| [Nginx: HTTPS](https://nginx.org/en/docs/http/configuring_https_servers.html), [HTTP/2](https://nginx.org/en/docs/http/ngx_http_v2_module.html), [redirección](https://nginx.org/en/docs/http/ngx_http_rewrite_module.html#return) y [límite de subida](https://nginx.org/en/docs/http/ngx_http_core_module.html#client_max_body_size) | Configurar HTTPS, redirigir las visitas y ajustar el tamaño de las subidas.                                                                                                                                                                                 |
| [WP-CLI: idioma](https://developer.wordpress.org/cli/commands/language/core/install/), [instalación existente](https://developer.wordpress.org/cli/commands/core/is-installed/), [ajustes](https://developer.wordpress.org/cli/commands/option/update/) y [contenido](https://developer.wordpress.org/cli/commands/post/create/)       | Activar el español, evitar reinstalar WordPress y preparar sus ajustes y entradas.                                                                                                                                                                          |
| [WP-CLI: configuración](https://developer.wordpress.org/cli/commands/config/set/), [WordPress: etiqueta generadora](https://developer.wordpress.org/reference/hooks/the_generator/) y [Limit Login Attempts Reloaded](https://docs.limitloginattempts.com/plugin-settings/general-settings/setting-max-login-attempts)                 | Bloquear el editor de archivos, quitar la versión y localizar el límite de intentos.                                                                                                                                                                        |
| ChatGPT 11 y 13/12/2026                                                                                                                                                                                                                                                                                                                | Lo usé para corregir los scripts, resolver errores y revisar la sintaxis. También me ayudó a preparar la configuración de HTTPS y a crear la parte de `lemp.sh` que genera las contraseñas automáticamente dentro de Debian si no existe un archivo `.env`. |
