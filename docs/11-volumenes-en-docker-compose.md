# 11 · Volúmenes en Docker Compose

[⬅ Anterior: Docker Compose](10-docker-compose.md) · [Índice](../README.md)

---

## 🎯 Objetivo

Usar en `docker-compose.yml` los dos tipos de volumen del [módulo 06](06-volumenes.md):

- **Volumen administrado por ti** (*bind mount*): un archivo o una carpeta **de tu PC** compartida con el contenedor.
- **Volumen administrado por Docker** (volumen con nombre): Docker guarda los datos en su propio almacén, y **sobreviven aunque borres el contenedor**.

Y entender **qué borra y qué no** cada comando de Compose (`stop`, `down`, `down -v`).

---

## 1. Repaso: los dos tipos de volumen

| | Administrado **por ti** (bind mount) | Administrado **por Docker** (volumen con nombre) |
|---|---|---|
| ¿Dónde están los datos? | En una carpeta o archivo **de tu PC** que tú eliges | En el almacén de Docker: `/var/lib/docker/volumes/...` |
| ¿Cómo se escribe? | Empieza por **una ruta**: `./main.py`, `./datos`, `/home/...` | Empieza por **un nombre**: `db-data` |
| ¿Para qué se usa? | Compartir **tus archivos** (código, configuración) con el contenedor y ver los cambios al momento | Guardar **datos del programa** (bases de datos...) para que no se pierdan |
| ¿Hay que declararlo al final del archivo? | ❌ No | ✅ Sí, en `volumes:` de la raíz |
| ¿`docker compose down -v` lo borra? | ❌ Nunca: son tus archivos | ✅ Sí |
| En `docker run` | `-v "$(pwd)/main.py":/main.py` | `-v db-data:/var/lib/mysql` |

> 🔑 **La regla para distinguirlos:** mira lo que hay **antes de los dos puntos**.
> - Si es una **ruta** (empieza por `./`, `../` o `/`), es un **bind mount**.
> - Si es un **nombre** sin barras, es un **volumen de Docker**.

---

## 2. Nuestro `docker-compose.yml`

Lo nuevo de esta lección son los `volumes:` de `ubuntu`, el servicio `mysql` y el bloque `volumes:` de la raíz:

```yaml
services:
  # El nombre del servicio es ubuntu y es asignado por el usuario
  ubuntu:
    # La imagen que se va a utilizar para crear el contenedor
    image: ubuntu:latest
    # El nombre que se le va a dar al contenedor (reemplaza el nombre cuando hacemos docker run -dit --name nombre_container ubuntu:latest)
    container_name: ubuntu
    # generar una terminal interactiva para el contenedor
    tty: true
    # volumen administrado por mi (archivos propios)
    # volumes = carpetas compartidas entre el contenedor y la PC, se puede usar para compartir archivos entre el contenedor y la PC
    # el primer valor es la ruta de la carpeta en la PC, ":" el segundo valor es la ruta de la carpeta en el contenedor
    volumes:
      - "./main.py:/main.py"

  nginx:
    image: nginx
    container_name: nginx
    # ports = puertas de TU PC hacia el contenedor ("HOST:CONTENEDOR")
    # solo sirven para entrar desde fuera (navegador), NO para hablar entre contenedores
    ports:
      - "80:80"
      - "443:443"
    networks:
      # networks = a qué redes se conecta este contenedor (para hablar con otros contenedores)
      # el nombre de esta red es el que se define en el bloque networks, si no se define una red, docker-compose crea una red por defecto
      # en este caso docker-curso es el nombre de la red que se define/usa abajo en el bloque de networks
      - docker-curso

  # se pueden agregar mas sevicios, solo es necesario agregar
  #un nombre de servicio en la misma identación
  redis:
    image: redis
    container_name: redis
    ports:
      - "6379:6379"

  mysql:
    image: mysql
    container_name: mysql
    ports:
      - "3312:3306"
    # volumens administrados por docker (volúmenes de docker)
    # los volúmenes de docker son administrados por docker, se pueden usar para guardar datos de manera persistente, aunque se borre el contenedor, los datos se mantienen
    # el primer valor es el nombre del volumen, ":" el segundo valor es la ruta de la carpeta en el contenedor
    # en este caso el volumen se llama "db-data" que fue establecido en el bloque de volumes, y se va a crear un volumen llamado "db-data" en docker
    volumes:
      - "db-data:/var/lib/mysql"

volumes:
  # aqui van los nombres de los volúmenes que se van a utilizar, si no se define un volumen, docker-compose crea un volumen por defecto
  # en este caso el volumen se llama "db-data" y se va a crear un volumen llamado "db-data" en docker
  db-data:

# se pueden agregar redes
networks:
  # aqui va el nombre de la red que se va a utilizar,
  # se puede asignar una red ya existente dentro de docker (docker network ls)
  # en este caso docker-curso es una red ya existente en nuestro docker
  docker-curso:
    # external significa que la red ya existe y no se va a crear una nueva red, si se pone false se va a crear una nueva red
    external: true
```

> 💡 Quitaste la línea `version: "3"`. Bien hecho: estaba obsoleta ([módulo 10](10-docker-compose.md)).

### Línea por línea (lo nuevo)

| Clave | Qué hace | Equivalente en `docker run` |
|-------|----------|-----------------------------|
| `volumes: - "./main.py:/main.py"` (en `ubuntu`) | **Bind mount**: tu `main.py` aparece dentro del contenedor como `/main.py` | `-v "$(pwd)/main.py":/main.py` |
| `ports: - "3312:3306"` (en `mysql`) | MySQL escucha en el `3306` del contenedor; desde tu PC entras por el `3312` | `-p 3312:3306` |
| `volumes: - "db-data:/var/lib/mysql"` (en `mysql`) | **Volumen de Docker**: la carpeta de datos de MySQL se guarda en el volumen `db-data` | `-v db-data:/var/lib/mysql` |
| `volumes:` + `db-data:` (en la raíz) | **Declara** el volumen para que Compose lo cree | `docker volume create db-data` |

Así, los servicios nuevos equivalen aproximadamente a:

```bash
docker run -d -t --name ubuntu -v "$(pwd)/main.py":/main.py ubuntu:latest
docker volume create docker-curso_db-data
docker run -d --name mysql -p 3312:3306 -v docker-curso_db-data:/var/lib/mysql mysql
```

---

## 3. 🚨 Ojo: tu MySQL no llegó a arrancar

El servicio `mysql` **no tiene contraseña**, y la imagen de MySQL **se niega a arrancar sin ella** (lo vimos en el [módulo 05](05-variables-de-entorno.md)). Lo reproduje con un proyecto de prueba igual al tuyo:

```
mysql-sin   Exited (1) 4 seconds ago

[ERROR] [Entrypoint]: Database is uninitialized and password option is not specified
    You need to specify one of the following as an environment variable:
    - MYSQL_ROOT_PASSWORD
    - MYSQL_ALLOW_EMPTY_PASSWORD
    - MYSQL_RANDOM_ROOT_PASSWORD
```

**Consecuencia:** tu volumen `docker-curso_db-data` existe, pero **está vacío**. MySQL se apagó antes de guardar nada:

```bash
docker run --rm -v docker-curso_db-data:/datos:ro alpine du -sh /datos
# 4.0K    /datos           ← vacío
```

Un MySQL funcionando ocupa unos 195 MB en el volumen. Lo medí en la prueba.

> 💡 El comando de arriba sirve para **mirar dentro de cualquier volumen**. Crea un contenedor temporal (`--rm`) de `alpine`, monta el volumen en `/datos` en modo solo lectura (`:ro`) y cuenta cuánto ocupa (`du -sh`). Para ver los archivos: `... alpine ls -A /datos`.

### La solución: `environment:`

```yaml
  mysql:
    image: mysql
    container_name: mysql
    ports:
      - "3312:3306"
    environment:
      MYSQL_ROOT_PASSWORD: contraseña
    volumes:
      - "db-data:/var/lib/mysql"
```

`environment:` es el equivalente de `-e` en `docker run`.

### Mejor todavía: la contraseña en un archivo `.env`

Tu repositorio está en GitHub, así que una contraseña escrita en `docker-compose.yml` **se publica**. Compose lee automáticamente un archivo llamado **`.env`** que esté **en la misma carpeta**, y puedes usar sus variables con `${NOMBRE}`:

**`.env`** (este archivo NO se sube: ya está en tu `.gitignore`)

```
MYSQL_ROOT_PASSWORD=contraseña
```

**`docker-compose.yml`**

```yaml
    environment:
      MYSQL_ROOT_PASSWORD: ${MYSQL_ROOT_PASSWORD}
```

Lo comprobé: `docker compose config` muestra el valor ya sustituido (`MYSQL_ROOT_PASSWORD: secreta`).

> 💡 `docker compose config` muestra la contraseña real en pantalla. Úsalo para comprobar, pero no copies su salida a ningún sitio público.

---

## 4. Volumen administrado por ti (bind mount)

```yaml
    volumes:
      - "./main.py:/main.py"
#         │         └── ruta DENTRO del contenedor
#         └──────────── ruta en TU PC
```

| Parte | Significado |
|-------|-------------|
| `./main.py` | Ruta **en tu PC**. `./` = **la carpeta donde está el `docker-compose.yml`**, así que es `docker-curso/main.py` |
| `:` | Separa los dos lados |
| `/main.py` | Dónde aparece **dentro del contenedor** |

> 💡 **Ventaja frente a `docker run`:** en el [módulo 06](06-volumenes.md) escribías `"$(pwd)/carpeta"`. En Compose basta con `./`, y siempre se refiere a la carpeta del `docker-compose.yml`, estés donde estés.

> ⚠️ **Ojo con tu comentario** *"volumes = carpetas compartidas..."*: no solo carpetas. Como en tu caso, también puedes compartir **un solo archivo**.

### Los cambios se ven al momento

Es **el mismo archivo**, no una copia. Si lo editas en tu PC, el contenedor ve el cambio al instante, sin reiniciar nada. Lo comprobé añadiendo una línea a `main.py` desde el PC:

```bash
docker compose exec ubuntu cat /main.py
# print('hola mundo')
# print('cambio')          ← la línea que añadí en el PC
```

> 🆚 Es justo lo contrario que `COPY` en un Dockerfile ([módulo 08](08-imagenes-y-dockerfile.md)). `COPY` hace una **copia** dentro de la imagen al construirla; si luego cambias el archivo, la imagen no se entera hasta que hagas otro `docker build`.

### ⚠️ Ojo 1: el contenedor `ubuntu` no puede ejecutar `main.py`

La imagen `ubuntu` **no trae Python**:

```bash
docker compose exec ubuntu python3 /main.py
# → falla: python3 no está instalado (lo comprobé: "python3: no instalado")
```

Puedes **ver** el archivo, pero no ejecutarlo. Si quieres ejecutarlo, usa una imagen que tenga Python:

```yaml
  python:
    image: python:3.12-slim
    volumes:
      - "./main.py:/app/main.py"
    command: python3 /app/main.py
```

```bash
docker compose up python
# python-1  | hola mundo
```

Lo comprobé: imprime `hola mundo` y termina con `Exited (0)`, porque es un contenedor de **tarea**, como en el [módulo 09](09-dockerizar-script-python.md). Gracias al bind mount, si cambias `main.py` **no hace falta reconstruir nada**: basta con volver a ejecutarlo.

> 💡 `command:` sustituye al `CMD` de la imagen, igual que escribir un comando después de la imagen en `docker run` ([módulo 08](08-imagenes-y-dockerfile.md)).

### ⚠️ Ojo 2: si la ruta de tu PC no existe, Docker crea una carpeta

Si te equivocas al escribir la ruta (por ejemplo `./mian.py`), Docker **no da error**: crea una **carpeta vacía** con ese nombre, y además **de root**. Lo comprobé con `./noexiste.py`:

```bash
ls -ld noexiste.py
# drwxr-xr-x 2 root root ... noexiste.py      ← ¡una carpeta, no un archivo!
```

Si te aparece una carpeta rara en el proyecto, revisa la ruta del `docker-compose.yml`. Para borrarla necesitas `sudo rm -r nombre`, porque es de root.

### ⚠️ Ojo 3: compartir un archivo suelto vs una carpeta

Algunos programas guardan creando un **archivo nuevo** que sustituye al anterior, en vez de modificar el que ya existía. Con un **archivo suelto** compartido, el contenedor **se queda con la versión vieja**. Lo comprobé reemplazando `main.py` con `mv`:

| Montaje | ¿Ve el archivo reemplazado? |
|---------|-----------------------------|
| `"./main.py:/main.py"` (archivo) | ❌ Sigue viendo el contenido viejo, hasta hacer `docker compose restart ubuntu` |
| `"./:/carpeta"` (carpeta) | ✅ Ve el contenido nuevo al momento |

> 💡 Por eso es habitual compartir la **carpeta** del proyecto (`"./:/app"`) en vez de archivos sueltos. Si compartes un archivo y "no ve tus cambios", prueba con `restart`.

---

## 5. Volumen administrado por Docker (volumen con nombre)

```yaml
services:
  mysql:
    volumes:
      - "db-data:/var/lib/mysql"   # ① DENTRO del servicio: "usa el volumen db-data aquí"

volumes:                           # ② EN LA RAÍZ: "estos son los volúmenes del proyecto"
  db-data:
```

Funciona **igual que `networks:`** ([módulo 10](10-docker-compose.md)), con dos partes:

| Dónde | Qué hace | Parecido a... |
|-------|----------|---------------|
| ① Dentro de un servicio | Monta el volumen en una carpeta del contenedor | `docker run -v db-data:/var/lib/mysql` |
| ② En la raíz | **Declara** el volumen: Compose lo crea si no existe | `docker volume create db-data` |

`db-data:` termina en dos puntos y no lleva nada debajo. Es normal: significa "un volumen con las opciones por defecto".

### ¿Por qué `/var/lib/mysql`?

Es la carpeta donde **MySQL guarda sus bases de datos** dentro del contenedor. La imagen lo indica:

```bash
docker image inspect mysql --format '{{json .Config.Volumes}}'
# {"/var/lib/mysql":{}}
```

Cada imagen tiene su carpeta de datos (PostgreSQL usa `/var/lib/postgresql/data`, por ejemplo); se mira en su documentación de Docker Hub. Si montas el volumen en otra carpeta, los datos **no** se guardan en él.

### ⚠️ Ojo: el volumen NO se llama `db-data`

Tu comentario dice *"se va a crear un volumen llamado db-data en docker"*. Igual que con las redes, Compose le pone delante el **nombre del proyecto**:

```bash
docker volume ls
# DRIVER    VOLUME NAME
# local     docker-curso_db-data      ← <proyecto>_<volumen>
```

En el archivo lo sigues llamando `db-data`; el nombre largo es el que ves con los comandos `docker volume ...`.

| En la raíz escribes... | Volumen en Docker | ¿Lo crea Compose? | ¿`down -v` lo borra? |
|------------------------|-------------------|-------------------|----------------------|
| `db-data:` | `docker-curso_db-data` | ✅ | ✅ |
| `db-data:` + `name: mis-datos` | `mis-datos`, exactamente ese nombre | ✅ | ✅ |
| `db-data:` + `external: true` | `db-data`: **ya debe existir** (creado con `docker volume create`) | ❌ | ❌ |

Con `external: true`, si el volumen no existe, `up` falla con `external volume "db-data" not found`. Por ejemplo, para reutilizar el volumen `docker-curso` que creaste en el [módulo 06](06-volumenes.md):

```yaml
volumes:
  docker-curso:
    external: true
```

### ⚠️ Ojo: no existe un "volumen por defecto"

Tu comentario del bloque `volumes:` dice *"si no se define un volumen, docker-compose crea un volumen por defecto"*. No es así: con las redes sí existe `default`, pero con los volúmenes **no**. Si usas un volumen en un servicio y **olvidas declararlo** en la raíz, Compose da error:

```
service "mysql" refers to undefined volume db-data: invalid compose project
```

### ¿Dónde están los datos de verdad?

```bash
docker volume inspect docker-curso_db-data --format '{{.Mountpoint}}'
# /var/lib/docker/volumes/docker-curso_db-data/_data
```

Esa carpeta es de Docker y **no se toca a mano**: hace falta `sudo`, y puedes romper los datos. Para ver qué hay dentro, usa el truco de `alpine` de la [sección 3](#3--ojo-tu-mysql-no-llegó-a-arrancar).

---

## 6. ⭐ ¿Qué se borra con `down`? (lo que observaste)

Tu observación es **correcta**: después de `docker compose down`, los contenedores desaparecieron, pero el volumen `docker-curso_db-data` **siguió existiendo**.

Lo reproduje con un MySQL **con contraseña**, para ver que los **datos** también sobreviven:

```bash
docker compose up -d
# Crear una base de datos con una tabla y una fila
docker compose exec mysql mysql -uroot -p -e "CREATE DATABASE curso; CREATE TABLE curso.alumnos (nombre VARCHAR(20)); INSERT INTO curso.alumnos VALUES ('Ana');"

docker compose down              # adiós contenedores y red...
docker volume ls                 # ...pero el volumen sigue ahí (194.8M)

docker compose up -d             # contenedor NUEVO, mismo volumen
docker compose exec mysql mysql -uroot -p -e "SELECT * FROM curso.alumnos;"
# nombre
# Ana                ← ¡los datos siguen ahí! 🎉

docker compose down -v           # ahora sí: también borra el volumen
docker volume ls                 # el volumen ya no está, y los datos se perdieron
```

(`-p` sin nada más hace que MySQL te pida la contraseña. Espera unos segundos tras el `up`, porque MySQL tarda en arrancar).

### Qué borra cada comando

| | `stop` | `down` | `down -v` |
|---|---|---|---|
| Contenedores | ⏸️ Los detiene (siguen existiendo) | 🗑️ Los borra | 🗑️ Los borra |
| Red `<proyecto>_default` | ✅ Se queda | 🗑️ La borra | 🗑️ La borra |
| **Volúmenes con nombre** (`db-data`) | ✅ Se quedan | ✅ **Se quedan** | 🗑️ **Los borra** 🚨 |
| Volúmenes anónimos (ver abajo) | ✅ Se quedan | ✅ Se quedan | 🗑️ Solo los de los contenedores que borra en ese momento |
| Redes y volúmenes `external: true` | ✅ | ✅ | ✅ Nunca los toca |
| Archivos de un **bind mount** (`./main.py`) | ✅ | ✅ | ✅ Nunca: son tus archivos |
| Imágenes | ✅ | ✅ | ✅ (para borrarlas: `down --rmi all`) |

> 🔑 **Contenedores = desechables. Volúmenes = permanentes**, salvo que pidas borrarlos con `-v`. Por eso puedes hacer `down` y `up` todas las veces que quieras sin perder la base de datos.
>
> 🚨 `docker compose down -v` es **la forma más rápida de perder tus datos**. Úsalo solo cuando quieras empezar de cero.

---

## 7. El volumen "raro" de tu `docker volume ls`: volúmenes anónimos

En tu equipo también apareció esto:

```bash
docker volume ls
# local     74150dd241da5ad0d8c757ea7683cbcc4210e821a1f6263abfe47f01111f75ec
```

Es un **volumen anónimo**: no tiene nombre, solo un identificador aleatorio. Se crea así:

1. La imagen de MySQL **declara** que `/var/lib/mysql` debe ser un volumen (lo viste arriba con `docker image inspect`).
2. Si al crear el contenedor **no le montas ningún volumen** en esa carpeta, Docker crea uno **anónimo** automáticamente.

El tuyo se creó hoy a las 17:34, unos minutos antes que `docker-curso_db-data` (17:43). Lo más probable es que venga de un primer `up` del servicio `mysql` **antes de que le añadieras `volumes:`**. También está vacío, porque MySQL tampoco tenía contraseña.

> ⚠️ **Los volúmenes anónimos se quedan huérfanos.** En mi prueba, uno de ellos sobrevivió a `down` **y también a `down -v`**: el `-v` solo borra los anónimos de los contenedores que está borrando **en ese momento**, y ese contenedor ya se había borrado en el `down` anterior.

Para borrarlo, cuando quieras:

```bash
docker volume rm 74150dd241da5ad0d8c757ea7683cbcc4210e821a1f6263abfe47f01111f75ec
```

> 💡 También existe `docker volume prune`, que borra **todos** los volúmenes anónimos que no use ningún contenedor. Es cómodo, pero revisa antes `docker volume ls`.

> 💡 **Moraleja:** con imágenes de bases de datos, **monta siempre un volumen con nombre** en su carpeta de datos. Así sabes dónde están tus datos y no se acumulan volúmenes anónimos.

---

## 8. Tus comentarios del YAML, revisados

| Tu comentario | ¿Correcto? | Explicación |
|---------------|------------|-------------|
| *"volumen administrado por mi (archivos propios)"* | ✅ Sí | En Docker se llama **bind mount** |
| *"volumes = carpetas compartidas entre el contenedor y la PC"* | 🟡 A medias | Carpetas **o archivos sueltos**, como tu `main.py` |
| *"el primer valor es la ruta de la carpeta en la PC, el segundo... en el contenedor"* | ✅ Sí | `PC:CONTENEDOR`, el mismo orden que en `ports:` |
| *"los volúmenes de docker son administrados por docker... aunque se borre el contenedor, los datos se mantienen"* | ✅ Sí | Y lo comprobaste con `down`. Solo `down -v` los borra |
| *"el primer valor es el nombre del volumen, el segundo... la ruta en el contenedor"* | ✅ Sí | |
| *"se va a crear un volumen llamado db-data en docker"* | 🟡 A medias | Se llama **`docker-curso_db-data`** (`<proyecto>_<volumen>`) |
| *"si no se define un volumen, docker-compose crea un volumen por defecto"* | ❌ No | No hay volumen por defecto. Si no lo declaras: `refers to undefined volume` |

Así quedaría la parte de volúmenes con los comentarios corregidos y MySQL funcionando (validado con `docker compose config`):

```yaml
services:
  ubuntu:
    image: ubuntu:latest
    container_name: ubuntu
    tty: true
    # bind mount (administrado por mí): "RUTA_EN_MI_PC:RUTA_EN_EL_CONTENEDOR"
    # puede ser un archivo o una carpeta; ./ = la carpeta de este docker-compose.yml
    # es el MISMO archivo (no una copia): los cambios se ven al momento
    volumes:
      - "./main.py:/main.py"

  mysql:
    image: mysql
    container_name: mysql
    ports:
      - "3312:3306"
    # sin contraseña, MySQL no arranca; el valor se lee del archivo .env (que no se sube a git)
    environment:
      MYSQL_ROOT_PASSWORD: ${MYSQL_ROOT_PASSWORD}
    # volumen de Docker (administrado por Docker): "NOMBRE_DEL_VOLUMEN:RUTA_EN_EL_CONTENEDOR"
    # /var/lib/mysql es donde MySQL guarda sus datos; sobreviven a "down" (solo "down -v" los borra)
    volumes:
      - "db-data:/var/lib/mysql"

# declaración de los volúmenes de Docker (obligatoria: no hay volumen "por defecto")
# Compose crea el volumen con el nombre <proyecto>_<volumen> → docker-curso_db-data
volumes:
  db-data:
```

Para que funcione, crea el archivo `.env` junto al `docker-compose.yml` con `MYSQL_ROOT_PASSWORD=tu_contraseña`.

> ⚠️ Como el volumen `docker-curso_db-data` ya existe (vacío), MySQL lo inicializará en el primer `up` con contraseña. La contraseña **solo se aplica la primera vez**: cuando el volumen ya tiene una base de datos, cambiar `MYSQL_ROOT_PASSWORD` **no** cambia la contraseña. Para empezar de cero: `docker compose down -v`.

---

## ⚠️ Errores comunes

| Error / síntoma | Causa | Solución |
|-----------------|-------|----------|
| `mysql` en `Exited (1)` y en los logs `password option is not specified` | Falta la contraseña | `environment: MYSQL_ROOT_PASSWORD: ...` |
| `service "mysql" refers to undefined volume db-data` | El volumen se usa pero no está declarado en la raíz | Añade `volumes: db-data:` al final del archivo |
| `external volume "X" not found` | `external: true` pero el volumen no existe | `docker volume create X` |
| Aparece en tu proyecto una **carpeta** vacía de root con nombre de archivo | La ruta del bind mount estaba mal escrita y Docker creó una carpeta | Corrige la ruta; borra la carpeta con `sudo rm -r` |
| El contenedor no ve los cambios de un archivo compartido | El editor reemplazó el archivo y el contenedor sigue con el viejo | `docker compose restart SERVICIO`, o comparte la carpeta en vez del archivo |
| `python3: command not found` dentro de `ubuntu` | La imagen `ubuntu` no trae Python | Usa `python:3.12-slim` o un Dockerfile que lo instale ([módulo 09](09-dockerizar-script-python.md)) |
| Los datos de la base de datos desaparecieron | Hiciste `down -v`, o el volumen no estaba en la carpeta de datos correcta | Usa solo `down`; revisa la ruta (`/var/lib/mysql`) |
| Cambié `MYSQL_ROOT_PASSWORD` y sigue la contraseña vieja | La contraseña solo se usa al inicializar un volumen vacío | Usa la vieja, o empieza de cero con `down -v` (se pierden los datos) |

---

## ✅ Resumen

```yaml
services:
  app:
    volumes:
      - "./carpeta:/app"            # bind mount: RUTA de tu PC → empieza por ./ o /
  db:
    volumes:
      - "db-data:/var/lib/mysql"    # volumen de Docker: NOMBRE → hay que declararlo abajo

volumes:
  db-data:                          # se crea como <proyecto>_db-data
```

```bash
docker compose down        # borra contenedores y red; los volúmenes SE QUEDAN
docker compose down -v     # 🚨 también borra los volúmenes (y los datos)
docker volume ls           # ver volúmenes
docker run --rm -v VOLUMEN:/datos:ro alpine ls -A /datos   # mirar dentro de un volumen
```

- **Administrado por ti (bind mount):** una **ruta** de tu PC. Es el mismo archivo, así que los cambios se ven al momento. Nunca lo borra Compose.
- **Administrado por Docker (volumen con nombre):** un **nombre**, declarado en `volumes:` de la raíz. Se llama `<proyecto>_<volumen>` y sobrevive a `down`.
- **`down` conserva los volúmenes; `down -v` los borra.** Los contenedores son desechables y los datos no.
- Si una imagen declara un volumen y no le montas nada, Docker crea un **volumen anónimo** que puede quedarse huérfano.
- MySQL necesita **`MYSQL_ROOT_PASSWORD`**. Ponla en un **`.env`**, no en el YAML que subes a GitHub.
