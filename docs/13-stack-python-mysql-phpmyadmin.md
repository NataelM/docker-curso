# 13 · Un stack con Docker Compose: Python + MySQL + phpMyAdmin

[⬅ Anterior: Variables de entorno en Docker Compose](12-variables-de-entorno-en-docker-compose.md) · [Índice](../README.md) · [Siguiente: Docker Compose con build ➡](14-compose-con-build.md)

---

## 🎯 Objetivo

Montar un **stack**: varios servicios que **trabajan juntos** y se levantan con un solo `docker compose up -d`:

- **`mysql`**: la base de datos (de los módulos 11 y 12).
- **`phpadmin`**: phpMyAdmin, una **página web para manejar MySQL** desde el navegador.
- **`python`**: un contenedor con Python que ve **toda la carpeta del proyecto**, para ejecutar tus scripts.

Y entender **la diferencia entre un `docker-compose.yml` y un `Dockerfile`**.

---

## 1. ¿Qué es un stack?

Un **stack** es el conjunto de piezas que forman una aplicación: base de datos, panel web, código... Cada pieza es un **servicio** (un contenedor) y el `docker-compose.yml` dice cómo encajan.

> 💡 **Analogía:** una banda de música. Cada músico (servicio) toca su instrumento, y el `docker-compose.yml` es la **partitura** que dice quién toca, en qué orden entra y cómo se coordinan.

### Tu stack, dibujado

```
  TU PC (Raspberry Pi)
   navegador                                     tu carpeta docker-curso/
       │ localhost:8085                                      │ bind mount
  ┌────┼──────────── red docker-curso_default ───────────────┼─────┐
  │    ▼                                                     ▼     │
  │  ┌────────────────┐  mysql:3306  ┌─────────────┐  ┌──────────┐ │
  │  │ phpmyadmin :80 │ ───────────► │ mysql :3306 │  │  python  │ │
  │  └────────────────┘              └──────┬──────┘  │ /scripts │ │
  │                                         │         └──────────┘ │
  └─────────────────────────────────────────┼──────────────────────┘
                                            ▼
                                     volumen db-data
```

1. Tú abres **`http://localhost:8085`** en el navegador (`ports: "8085:80"`).
2. phpMyAdmin se conecta a MySQL **por la red interna**, usando el nombre **`mysql`** y el puerto **`3306`**.
3. MySQL guarda los datos en el volumen **`db-data`** (módulo 11) con la contraseña del **`.env`** (módulo 12).
4. El contenedor `python` ve tu carpeta del proyecto en **`/scripts`**.

---

## 2. Nuestro `docker-compose.yml`

Lo nuevo de esta lección es el servicio `python` (sustituye a `ubuntu`) y el servicio `phpadmin`. Ya no está `nginx`.

```yaml
services:
  # El nombre del servicio es python y es asignado por el usuario
  python:
    # image = imagen que se va a usar para crear el contenedor
    # en este caso se va a usar la imagen de python, que es una imagen oficial de docker
    image: python
    # tty = true, significa que el contenedor va a tener un terminal interactivo,
    # es decir, que se puede entrar al contenedor y ejecutar comandos dentro de él
    tty: true
    # container_name = nombre del contenedor, si no se pone, docker-compose le asigna un nombre aleatorio
    container_name: python
    #volumes = carpetas compartidas entre el contenedor y la máquina host
    # el primer valor es la ruta de la carpeta en la máquina host (en donde estas parado
    # en la terminal cuando ejecutas el docker compose up -d), ":" el segundo valor es la ruta de la carpeta
    # en el contenedor en este caso se va a compartir la carpeta donde estas parado en la terminal con la carpeta
    # y se va a crear un volumen llamado "scripts" en el contenedor
    volumes:
      - ".:/scripts"

  # ... redis y mysql igual que antes ...

  phpadmin:
    image: phpmyadmin:latest
    platform: linux/arm64/v8
    container_name: phpmyadmin
    depends_on:
      - mysql
    ports:
      - "8085:80"
    environment:
      # (comentario sobre el .env copiado del servicio mysql)
      - PMA_HOST=mysql
      - PMA_PORT=3306
```

### Línea por línea (lo nuevo)

| Línea | Qué significa |
|-------|---------------|
| `image: python` | Imagen oficial de Python. Al arrancar ejecuta `python3` (la consola de Python). |
| `- ".:/scripts"` | **Bind mount** de la carpeta del proyecto (`.` = "esta carpeta") en `/scripts` del contenedor. |
| `image: phpmyadmin:latest` | Imagen oficial de phpMyAdmin: una web para ver y editar bases de datos MySQL. |
| `platform: linux/arm64/v8` | Qué versión de la imagen descargar según el procesador (ver [sección 5](#5-platform-la-versión-de-la-imagen-para-tu-procesador)). |
| `depends_on: [mysql]` | "Arranca `mysql` **antes** que yo" (ver [sección 4](#4-depends_on-el-orden-de-arranque)). |
| `ports: "8085:80"` | El puerto `8085` de tu PC lleva al `80` del contenedor, donde está la web de phpMyAdmin. |
| `PMA_HOST=mysql` | Variable de la imagen phpMyAdmin: **a qué servidor** MySQL conectarse. `mysql` es el **nombre del servicio**. |
| `PMA_PORT=3306` | **En qué puerto** escucha ese MySQL **dentro** de la red. |

### ⚠️ Ojo: revisión de tus comentarios

| Tu comentario | ¿Correcto? | Aclaración |
|---|---|---|
| `tty: true` → "se puede entrar y ejecutar comandos dentro" | ⚠️ A medias | Lo que hace es **mantener vivo** el contenedor: `python3` sin terminal termina al instante (igual que `bash` en `ubuntu`, [módulo 10](10-docker-compose.md#por-qué-tty-true)). Lo comprobé: sin `tty`, el contenedor queda en `Exited (0)`. Entrar con `docker compose exec` funciona con o sin `tty`, pero solo si el contenedor está encendido. |
| `container_name` → "si no se pone, le asigna un nombre aleatorio" | ❌ | No es aleatorio: es `<proyecto>-<servicio>-1`, aquí sería `docker-curso-python-1` ([módulo 10](10-docker-compose.md#nombres-de-los-contenedores)). Los nombres aleatorios (`funny_hugle`...) son los de `docker run` sin `--name`. |
| `.` = "donde estás parado en la terminal" | ❌ | Las rutas relativas son **desde la carpeta del `docker-compose.yml`**, no desde donde estés. Lo comprobé ejecutando Compose desde `docs/` y desde `/tmp`: en los dos casos `.` fue `/home/jonat/Documents/docker-curso`. |
| "se va a crear un volumen llamado `scripts`" | ❌ | No se crea ningún volumen (`docker volume ls` no muestra nada nuevo). `/scripts` es **la carpeta dentro del contenedor** donde aparece tu carpeta. Es un bind mount, como `./main.py:/main.py` del [módulo 11](11-volumenes-en-docker-compose.md). |
| `platform` → "arm64 es la arquitectura de los procesadores de Apple (M1, M2...)" | ⚠️ A medias | También es la de **tu Raspberry Pi** (`uname -m` → `aarch64`). Lo de "con otra arquitectura no va a correr" es correcto (`exec format error`). |
| `depends_on` → "phpmyadmin no va a arrancar hasta que mysql esté corriendo" | ⚠️ A medias | Espera a que el **contenedor** `mysql` arranque, no a que MySQL esté **listo** para conexiones ([sección 4](#4-depends_on-el-orden-de-arranque)). |
| Comentario del `.env` en `phpadmin` | ❌ Sobra | Está copiado del servicio `mysql`. `PMA_HOST` y `PMA_PORT` no vienen del `.env` ni son secretos: se escriben directamente. |

> 💡 El servicio se llama **`phpadmin`** y el contenedor **`phpmyadmin`**. En los comandos de Compose va el del **servicio**: `docker compose logs phpadmin`. En los de Docker, el del **contenedor**: `docker logs phpmyadmin`.

---

## 3. phpMyAdmin habla con MySQL (puertos vs redes, en la práctica)

Aquí se ve la regla del [módulo 10](10-docker-compose.md#6-puertos-y-redes-en-docker-compose-) en un caso real. MySQL tiene **dos puertas**:

| ¿Quién se conecta? | ¿A qué dirección? | ¿Por qué? |
|---|---|---|
| **phpMyAdmin** (otro contenedor) | **`mysql:3306`** | Están en la misma red (`docker-curso_default`): se usa el **nombre del servicio** y el **puerto del contenedor**. |
| **Tú, desde tu PC** | **`localhost:3312`** | Entras por la puerta de `ports: "3312:3306"`. |

Lo comprobé desde dentro del contenedor `phpmyadmin`:

```
mysql → 172.19.0.3     ← el nombre "mysql" se resuelve solo (DNS de Compose)
mysql:3306 → OK
mysql:3312 → Connection refused   ← 3312 es una puerta de TU PC, no existe dentro de la red
```

> ⚠️ Por eso **`PMA_PORT=3306` es correcto** y `3312` fallaría. El número de la izquierda de `ports:` solo sirve desde tu PC.

### Entrar a phpMyAdmin

1. Abre **`http://localhost:8085`** (desde otro equipo de tu red: `http://IP-de-la-Pi:8085`).
2. Usuario: **`root`**. Contraseña: la del **`.env`** (`MYSQL_ROOT_PASSWORD`).

---

## 4. `depends_on`: el orden de arranque

`depends_on` le dice a Compose **en qué orden** arrancar los servicios: primero `mysql`, después `phpadmin`.

Lo que **no** hace es **esperar a que MySQL esté listo**. Lo comprobé con un proyecto de prueba:

| Momento | Qué pasó |
|---|---|
| Segundo 0 | Compose arranca `mysql` y, justo después, el otro servicio |
| Segundo 0 | El otro servicio intenta conectar a `mysql:3306` → **todavía no** |
| Segundo ~10 | MySQL escribe `ready for connections` |

> 💡 **Analogía:** `depends_on` es "enciende el horno antes de meter la pizza", pero no espera a que el horno **esté caliente**.

En tu stack no es grave: si abres phpMyAdmin justo al arrancar y MySQL aún no está listo, verás un error de conexión. **Espera unos segundos y recarga.**

Otra cosa que hace: si levantas solo phpMyAdmin, Compose **arranca también MySQL** porque depende de él:

```bash
docker compose up -d phpadmin    # arranca mysql y phpadmin
```

---

## 5. `platform`: la versión de la imagen para tu procesador

Las imágenes oficiales vienen en **varias versiones**, una por tipo de procesador (`amd64` en la mayoría de PCs, `arm64` en la Raspberry Pi y en los Mac M1/M2...). `platform` elige cuál descargar.

| Pregunta | Respuesta |
|---|---|
| ¿Qué procesador tiene tu Pi? | `uname -m` → `aarch64`, que es `linux/arm64/v8` |
| ¿phpMyAdmin tiene versión para él? | ✅ Sí (`docker manifest inspect phpmyadmin` lista `amd64`, `arm64/v8`, `arm/v7`...) |
| ¿Hace falta la línea `platform`? | **No** en tu caso: sin ella Docker elige sola la versión de tu procesador. No molesta. |
| ¿Y si pongo una que no es la mía? | El programa no puede ejecutarse. Lo comprobé con `--platform linux/amd64` en la Pi: `exec format error`. |

> 💡 Si el curso usa otro equipo (por ejemplo un Mac), por eso aparece esa línea. Úsala solo si una imagen no arranca en tu máquina por la arquitectura.

---

## 6. El contenedor `python`: tu carpeta dentro de Python

Gracias a `".:/scripts"`, todo lo que hay en `docker-curso/` aparece en `/scripts`:

```bash
docker compose exec python ls /scripts
# CHEATSHEET.md  Dockerfile  Dockerfile.python  README.md  docker-compose.yml  docs  entrypoint.sh  main.py ...

docker compose exec python python3 /scripts/main.py
# hola mundo
```

Es un bind mount de **carpeta**, así que si editas o creas un script en tu PC, el contenedor lo ve **al momento** sin reiniciar nada (módulo 11).

> 💡 Comparado con el [módulo 09](09-dockerizar-script-python.md): allí **metías** el script en una imagen con `COPY` y había que reconstruirla con cada cambio. Aquí usas la imagen `python` tal cual y **compartes** la carpeta. Ver la [sección 8](#8-docker-compose-vs-dockerfile).

---

## 7. ⚠️ Ojo: quitar servicios del `docker-compose.yml` no borra sus contenedores

Quitaste `ubuntu` y `nginx` del archivo, pero sus contenedores **siguen encendidos** desde antes:

```bash
docker compose ps
# NAME   ...  SERVICE  ...  STATUS
# nginx       nginx         Up 29 hours    ← ya no está en el archivo
# ubuntu      ubuntu        Up 29 hours    ← ya no está en el archivo
```

Compose los llama **contenedores huérfanos** (*orphan containers*) y avisa al hacer `up`:

```
Found orphan containers (ubuntu, nginx) for this project. If you removed or renamed this service
in your compose file, you can run this command with the --remove-orphans flag to clean it up.
```

Para borrarlos:

```bash
docker compose up -d --remove-orphans
```

> 📝 **Nota:** al quitar `nginx`, **ningún servicio usa ya la red `docker-curso`**, pero el bloque `networks: docker-curso: external: true` sigue al final del archivo. No da error (Compose la ignora); simplemente ya no hace nada.

---

## 8. Docker Compose vs Dockerfile

Los dos son archivos de texto que "describen" algo, por eso es fácil confundirlos. Pero hacen **cosas distintas**:

| | `Dockerfile` | `docker-compose.yml` |
|---|---|---|
| **¿Qué describe?** | Cómo **fabricar una imagen** | Qué **contenedores** crear y cómo conectarlos |
| **¿Qué produce?** | **Una imagen** | **Contenedores** (+ red y volúmenes) |
| **¿Cuántas cosas?** | Una sola imagen | Varios servicios a la vez (un stack) |
| **Comando** | `docker build -t nombre .` | `docker compose up -d` |
| **Equivale a...** | Escribir a mano los pasos de instalación | Escribir a mano varios `docker run` |
| **Formato** | Instrucciones en mayúsculas: `FROM`, `RUN`, `COPY`... | YAML: `services:`, `image:`, `ports:`... |
| **¿Cuándo actúa?** | Al **construir** (una vez) | Al **arrancar** los contenedores |
| **En tu proyecto** | `Dockerfile` (módulo 08), `Dockerfile.python` (módulo 09) | `docker-compose.yml` (módulos 10–13) |

> 💡 **Analogía:** el `Dockerfile` es la **receta** de un plato. El `docker-compose.yml` es el **pedido de la mesa**: "un plato de estos, otro de aquellos, todo servido a la vez y en la misma mesa".

### Trabajan juntos

```
 Dockerfile ──docker build──► IMAGEN ──usada por──► docker-compose.yml ──up──► CONTENEDORES
 (receta)                    (plato)               (pedido de la mesa)
```

Todas las imágenes de tu stack (`python`, `mysql`, `phpmyadmin`, `redis`) **también salieron de un Dockerfile**, uno que escribió otra persona y subió a Docker Hub. Tu `docker-compose.yml` solo las **usa** con `image:`.

> 💡 Compose también puede construir una imagen a partir de tu propio Dockerfile, con `build:` en lugar de `image:` ([módulo 14](14-compose-con-build.md)).

### Cosas parecidas que no son lo mismo

| En el `Dockerfile` | En el `docker-compose.yml` | Diferencia |
|---|---|---|
| `ENV NOMBRE=valor` ([08](08-imagenes-y-dockerfile.md)) | `environment:` ([12](12-variables-de-entorno-en-docker-compose.md)) | `ENV` queda **dentro de la imagen**, igual para todos. `environment` se pone **al crear el contenedor**, y puede cambiar sin reconstruir. |
| `COPY . /app` ([08](08-imagenes-y-dockerfile.md), [09](09-dockerizar-script-python.md)) | `volumes: - ".:/scripts"` ([11](11-volumenes-en-docker-compose.md), 13) | `COPY` hace una **foto** de los archivos al construir: si cambian, hay que reconstruir. El bind mount **comparte** los archivos: los cambios se ven al momento. |

---

## ⚠️ Errores comunes

| Error / síntoma | Causa | Solución |
|-----------------|-------|----------|
| `Found orphan containers (...)` | Quitaste servicios del archivo y sus contenedores siguen ahí | `docker compose up -d --remove-orphans` |
| phpMyAdmin no conecta justo al arrancar | `depends_on` no espera a que MySQL esté listo | Espera unos segundos y recarga |
| phpMyAdmin no conecta con `PMA_PORT=3312` | `3312` es el puerto de tu PC, no el de la red | `PMA_PORT=3306` |
| phpMyAdmin no conecta con `PMA_HOST=localhost` | `localhost` dentro de un contenedor es **él mismo** | Usa el nombre del servicio: `mysql` |
| `exec format error` | La imagen es de otro procesador (`platform` equivocado) | Quita `platform` o pon el de tu máquina |
| El contenedor `python` aparece `Exited (0)` | Falta `tty: true` | Añádelo |
| `/scripts` no tiene mis archivos | Ruta relativa mal entendida | `.` es la carpeta del `docker-compose.yml` |

---

## ✅ Resumen

```yaml
services:
  python:
    image: python
    tty: true                     # mantiene vivo python3
    volumes:
      - ".:/scripts"              # la carpeta del docker-compose.yml → /scripts

  phpadmin:
    image: phpmyadmin:latest
    depends_on:
      - mysql                     # arranca mysql antes (pero no espera a que esté listo)
    ports:
      - "8085:80"                 # http://localhost:8085
    environment:
      - PMA_HOST=mysql            # nombre del SERVICIO
      - PMA_PORT=3306             # puerto DEL CONTENEDOR, no el 3312
```

```bash
docker compose exec python python3 /scripts/main.py   # ejecutar un script de tu carpeta
docker compose up -d --remove-orphans                 # borrar contenedores de servicios que quitaste
```

- Un **stack** es un grupo de servicios que trabajan juntos, definidos en un solo `docker-compose.yml`.
- Entre contenedores: **nombre del servicio + puerto del contenedor** (`mysql:3306`). Desde tu PC: **`localhost` + puerto de la izquierda** (`localhost:3312`).
- **`depends_on`** = orden de arranque, no "esperar a que esté listo".
- **`platform`** elige la versión de la imagen para tu procesador; normalmente Docker lo hace solo.
- Las rutas relativas (`.`) son **desde la carpeta del `docker-compose.yml`**.
- Quitar un servicio del archivo **no** borra su contenedor: `--remove-orphans`.
- **`Dockerfile` = receta para fabricar una imagen. `docker-compose.yml` = qué contenedores crear con esas imágenes y cómo conectarlos.**
