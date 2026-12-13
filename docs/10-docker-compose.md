# 10 · Docker Compose

[⬅ Anterior: Dockerizar un script de Python](09-dockerizar-script-python.md) · [Índice](../README.md)

---

## 🎯 Objetivo

Dejar de escribir comandos `docker run` larguísimos y definir **todos los contenedores de un proyecto en un solo archivo**, que se levanta con un solo comando.

---

## 1. ¿Qué problema resuelve?

Imagina una aplicación con una web, una base de datos y una caché. Con lo que sabemos hasta ahora, tendrías que:

```bash
docker network create mi-app
docker volume create datos
docker run -d --name db --network mi-app -v datos:/var/lib/mysql -e MYSQL_ROOT_PASSWORD=... mysql
docker run -d --name cache --network mi-app redis
docker run -d --name web --network mi-app -p 8080:80 mi-web
```

Son muchos comandos que hay que **recordar, escribir en orden y repetir** cada vez. Y si lo hace otra persona, tiene que copiarlos exactamente igual.

**Docker Compose** es una herramienta que lee un archivo **`docker-compose.yml`** donde **describes** qué contenedores quieres, y se encarga de crearlos todos:

```bash
docker compose up -d      # levanta TODO lo que dice el archivo
docker compose down       # lo borra todo
```

> 💡 **Analogía:** `docker run` es pedir los platos uno por uno al camarero. `docker-compose.yml` es el **menú completo apuntado en un papel**: se lo das y te traen todo.

> 💡 El archivo **es documentación**: cualquiera que lo lea sabe qué contenedores tiene el proyecto y cómo están configurados. Además se puede subir a Git.

---

## 2. El formato YAML (lo mínimo)

`docker-compose.yml` está escrito en **YAML**, un formato de texto basado en **sangría** (espacios al inicio de la línea).

```yaml
clave: valor            # un dato
padre:                  # una sección
  hijo: valor           # dentro de "padre" (2 espacios más)
  otro_hijo: valor
lista:
  - elemento 1          # los guiones son elementos de una lista
  - elemento 2
# esto es un comentario
```

> ⚠️ **Reglas que más errores causan:**
> - La sangría se hace con **espacios, nunca con tabuladores**.
> - Los elementos al **mismo nivel** deben tener **exactamente la misma sangría**.
> - Después de los dos puntos va **un espacio**: `image: ubuntu` ✅, `image:ubuntu` ❌.

---

## 3. Nuestro `docker-compose.yml`

```yaml
# la version indica las reglas de sintaxis que se van
# a utilizar en el archivo docker-compose
version: "3"

services:
  # El nombre del servicio es ubuntu y es asignado por el usuario
  ubuntu:
    # La imagen que se va a utilizar para crear el contenedor
    image: ubuntu:latest
    # El nombre que se le va a dar al contenedor (reemplaza el nombre cuando hacemos docker run -dit --name nombre_container ubuntu:latest)
    container_name: ubuntu
    # generar una terminal interactiva para el contenedor
    tty: true

  nginx:
    image: nginx
    container_name: nginx
    #ports es un mapeo de puertos, el primer puerto es el del host y el segundo es el del contenedor
    # aqu se manejan las redes, el contenedor tiene su propia red y el host tiene su propia red, para que se puedan comunicar se hace un mapeo de puertos
    ports:
      - "80:80"
      - "443:443"
    networks:
      # el nombre de esta red es el que se define en el bloque networks, si no se define una red, docker-compose crea una red por defecto
      # con el nombre del proyecto y el nombre del servicio
      # en este caso docker-curso es el nombre de la red que se define/usa abajo en el bloque de networks
      - docker-curso

  # se pueden agregar mas sevicios, solo es necesario agregar
  #un nombre de servicio en la misma identación
  redis:
    image: redis
    container_name: redis
    ports:
      - "6379:6379"

# se pueden agregar redes
networks:
  # aqui va el nombre de la red que se va a utilizar,
  # se puede asignar una red ya existente dentro de docker (docker network ls)
  # en este caso docker-curso es una red ya existente en nuestro docker
  docker-curso:
    # external significa que la red ya existe y no se va a crear una nueva red, si se pone false se va a crear una nueva red
    external: true
```

> 💡 Los puertos (`ports:`) y las redes (`networks:`) se explican en la [sección 6](#6-puertos-y-redes-en-docker-compose-).

### Línea por línea

| Clave | Qué hace | Equivalente en `docker run` |
|-------|----------|-----------------------------|
| `version: "3"` | Versión del formato. **Ya no se usa** (ver abajo) | — |
| `services:` | Lista de **servicios** (contenedores) del proyecto | — |
| `ubuntu:` / `nginx:` / `redis:` | **Nombre del servicio**. Lo eliges tú | — |
| `image: ubuntu:latest` | Imagen de la que se crea el contenedor | `docker run ubuntu:latest` |
| `container_name: ubuntu` | Nombre del contenedor | `--name ubuntu` |
| `tty: true` | Le da una terminal (pseudo-TTY) al contenedor | `-t` |
| `ports: - "80:80"` | Publica un puerto: `HOST:CONTENEDOR` | `-p 80:80` |
| `networks: - docker-curso` (dentro del servicio) | A qué red(es) se conecta **este** servicio | `--network docker-curso` |
| `networks:` (al final, sin sangría) | **Declara** las redes que usa el archivo | `docker network create` |
| `external: true` | La red **ya existe**: Compose no la crea, solo la usa | — |

Así, cada servicio equivale aproximadamente a:

```bash
docker run -d -t --name ubuntu ubuntu:latest
docker run -d --name nginx -p 80:80 -p 443:443 --network docker-curso nginx
docker run -d --name redis -p 6379:6379 redis
```

### ¿Servicio o contenedor?

- **Servicio** = la **definición** en el archivo (`ubuntu:`, `redis:`): "quiero un contenedor así".
- **Contenedor** = lo que Docker crea a partir de esa definición.

Normalmente hay un contenedor por servicio, así que en la práctica casi se usan como sinónimos.

### ⚠️ `version` está obsoleto

Al usar el archivo, Docker avisa:

```
WARN the attribute `version` is obsolete, it will be ignored,
please remove it to avoid potential confusion
```

Antes, `version: "3"` indicaba qué reglas de sintaxis usar. Las versiones actuales de Docker Compose **lo ignoran**: puedes **borrar esa línea** sin problema. La verás en muchos tutoriales antiguos.

### ¿Por qué `tty: true`?

Es el mismo problema del [módulo 03](03-interactuar-con-contenedores.md#3-contenedores-sin-servicios-por-qué-se-apaga-mi-contenedor): la imagen `ubuntu` solo ejecuta `bash`, que **termina al instante** si no tiene una terminal. Sin `tty: true`, el contenedor se apagaría nada más arrancar.

Lo comprobé con un proyecto de prueba con alpine:

```
prueba-tmp-con-tty-1   Up 2 seconds               ← con tty: true, sigue vivo
prueba-tmp-sin-tty-1   Exited (0) 2 seconds ago   ← sin tty, se apaga
```

| `docker run` | `docker-compose.yml` |
|--------------|----------------------|
| `-t` | `tty: true` |
| `-i` | `stdin_open: true` |
| `-it` | Las dos |

> 💡 `nginx` y `redis` **no necesitan** `tty`, porque son **servicios** que se quedan corriendo por sí solos (como MySQL).

### ¿Qué es Redis?

Una base de datos **en memoria**, muy rápida, que se usa mucho como **caché** (guardar datos temporales para no recalcularlos). Escucha en el puerto **6379**. Aquí la usamos como ejemplo de un segundo servicio.

> 💡 `image: redis` sin etiqueta = `redis:latest` (ver [módulo 08](08-imagenes-y-dockerfile.md)).

---

## 4. Comandos de Docker Compose

Todos se ejecutan **en la carpeta donde está el `docker-compose.yml`**.

> ⚠️ Si en la carpeta actual no hay `docker-compose.yml`, Compose **sube a las carpetas padre** a buscar uno, y si lo encuentra **usa ese**. Así puedes levantar sin querer un proyecto que no era. Comprueba siempre en qué carpeta estás (`pwd`). Si no encuentra ninguno en ninguna carpeta de arriba, da `no configuration file provided: not found`.

> ⚠️ El comando moderno es **`docker compose`** (con **espacio**). El antiguo, `docker-compose` (con guion), era un programa aparte que ya no se mantiene. Si ves `docker-compose` en un tutorial, cámbialo por `docker compose`.

| Comando | Qué hace | Parecido a... |
|---------|----------|---------------|
| `docker compose up -d` | **Crea y arranca** todos los servicios en segundo plano (descarga las imágenes si hace falta) | `docker run -d` × N |
| `docker compose up -d redis` | Solo el servicio `redis` | |
| `docker compose ps` | Lista los contenedores **de este proyecto** (`-a` incluye los detenidos) | `docker ps` |
| `docker compose logs` | Logs de todos los servicios (`-f` en vivo, o `logs redis` para uno) | `docker logs` |
| `docker compose exec ubuntu bash` | Entra en el contenedor del **servicio** `ubuntu` (no hace falta `-it`) | `docker exec -it` |
| `docker compose stop` | Detiene los contenedores (no los borra) | `docker stop` |
| `docker compose start` | Arranca los detenidos | `docker start` |
| `docker compose restart` | Reinicia | `docker restart` |
| `docker compose down` | **Detiene y borra** los contenedores **y la red** del proyecto | `docker rm -f` + `docker network rm` |
| `docker compose down -v` | Lo anterior **+ borra los volúmenes** del proyecto. 🚨 Se pierden los datos | |
| `docker compose pull` | Descarga o actualiza las imágenes | `docker pull` |
| `docker compose config` | Muestra el archivo **ya interpretado**. Sirve para detectar errores de YAML | |
| `docker compose ls` | Lista **todos los proyectos** de Compose del equipo | |

> 💡 Con `docker compose`, los comandos usan el **nombre del servicio** (`ubuntu`, `redis`), no el del contenedor.

### Flujo típico

```bash
cd docker-curso
docker compose up -d            # levantar
docker compose ps               # ¿está todo "Up"?
docker compose exec ubuntu bash # entrar a mirar
docker compose logs -f redis    # ver qué pasa
docker compose down             # recoger todo al terminar
```

### Añadir un servicio a un proyecto que ya está corriendo

Si añades `redis` al archivo **después** de haber hecho `up`, basta con repetirlo:

```bash
docker compose up -d
```

Compose compara el archivo con lo que está corriendo y **solo crea o recrea lo que cambió**: crea `redis` y deja `ubuntu` como está.

---

## 5. Lo que Compose hace por ti

### Nombre del proyecto

Compose agrupa todo en un **proyecto**, que por defecto se llama **como la carpeta**: `docker-curso`.

```bash
docker compose ls
# NAME           STATUS       CONFIG FILES
# docker-curso   running(1)   /home/.../docker-curso/docker-compose.yml
```

### Red automática + nombres de servicio como DNS ⭐

Al hacer `up`, Compose **crea una red** para el proyecto llamada **`<proyecto>_default`** (aquí `docker-curso_default`) y conecta todos los servicios a ella. Es una red `bridge` **propia**, así que, como vimos en el [módulo 07](07-redes.md), **los contenedores se encuentran por nombre**. En Compose ese nombre es el **nombre del servicio**:

```bash
docker compose exec ubuntu getent hosts redis
# 172.x.x.x   redis
```

(En la prueba con alpine: `con-tty` encontró a `otro` → `172.20.0.2  otro`).

> 💡 **No necesitas `docker network create` ni `--network`**: Compose lo hace solo. Desde `ubuntu`, una aplicación se conectaría a Redis con el host **`redis`** y el puerto **6379**, sin `ports:`.
>
> ⚠️ Esto vale para los servicios que **no** tienen `networks:`. En cuanto un servicio lleva su propio `networks:`, deja de estar en `_default` (ver [sección 6](#6-puertos-y-redes-en-docker-compose-)).

### Nombres de los contenedores

| ¿Tiene `container_name`? | Nombre del contenedor |
|--------------------------|-----------------------|
| ✅ `container_name: ubuntu` | `ubuntu` |
| ❌ No | `<proyecto>-<servicio>-<número>` → `docker-curso-redis-1` |

> ⚠️ `container_name` es cómodo, pero el nombre debe ser **único en todo el equipo**. Si ya existe un contenedor `ubuntu` creado con `docker run`, `docker compose up` fallará con `Conflict. The container name "/ubuntu" is already in use`. Bórralo con `docker rm -f ubuntu` o cambia el nombre.

### Etiquetas

Los contenedores creados por Compose llevan etiquetas que indican a qué proyecto y servicio pertenecen. Así `docker compose ps` sabe cuáles son "suyos":

```bash
docker inspect --format '{{index .Config.Labels "com.docker.compose.project"}}' ubuntu
# docker-curso
```

---

## 6. Puertos y redes en Docker Compose 🌐

En tu archivo aparecen `ports:` y `networks:`. Es normal confundirlas, porque **las dos tienen que ver con "comunicarse"**. Pero resuelven **dos problemas distintos**:

| Pregunta | Se resuelve con | Ejemplo en tu proyecto |
|----------|-----------------|------------------------|
| ¿Cómo entro **desde mi PC** a un contenedor? | **`ports:`** | Abrir `http://localhost` en el navegador y ver nginx |
| ¿Cómo habla **un contenedor con otro**? | Que estén en la **misma red** (**`networks:`**) | `ubuntu` conectándose a `redis` |

> 🔑 **`ports:` = de fuera hacia dentro** (tu PC → contenedor).
> **`networks:` = entre contenedores** (contenedor ↔ contenedor).
> Una **no sustituye** a la otra: un contenedor puede tener `ports:` y aun así no ver a los demás contenedores, que es lo que le pasa ahora a tu `nginx`.

### 6.1 Analogía: un edificio de oficinas

- **Tu PC** es la **calle**.
- Cada **contenedor** es una **oficina** del edificio.
- Una **red** es un **pasillo**. Las oficinas del mismo pasillo se visitan diciendo su nombre: "voy a la oficina `redis`". Si dos oficinas están en **pasillos distintos**, no hay forma de ir de una a otra.
- Un **puerto publicado** (`ports:`) es una **puerta a la calle**. Por ahí entra la gente de fuera, pero no sirve para ir de una oficina a otra: para eso está el pasillo.

### 6.2 Tu proyecto, dibujado

Así está **ahora mismo** (lo comprobé con `docker network inspect` y `docker port`):

```
                         TU PC  (la "calle")
    localhost:80 y :443                               localhost:6379
             │                                               │
             │ ports:                                        │ ports:
             ▼                                               ▼
┌──── red docker-curso ────┐    ┌──── red docker-curso_default ────┐
│                          │    │                                  │
│          nginx           │ ✖  │    ubuntu  ◄──────────►  redis   │
│                          │    │                                  │
└──────────────────────────┘    └──────────────────────────────────┘
```

| Contenedor | ¿En qué red está? ¿Por qué? | ¿Tiene `ports:`? | ¿Entro desde mi PC? | ¿Qué servicios lo ven por nombre? |
|------------|-----------------------------|------------------|---------------------|-----------------------------------|
| `ubuntu` | `docker-curso_default`: no tiene `networks:`, así que va a la red por defecto | No | No por red (sí con `docker compose exec`) | `redis` |
| `nginx` | `docker-curso`: su `networks:` dice **solo** esa | `80` y `443` | ✅ `http://localhost` | **Ninguno** de tus otros servicios |
| `redis` | `docker-curso_default`: no tiene `networks:` | `6379` | ✅ `localhost:6379` | `ubuntu` |

Lo que significa:

1. **`nginx` se ve desde tu PC** porque tiene `ports:`, pero **`ubuntu` y `redis` no lo ven** porque está en otra red (otro pasillo).
2. **`ubuntu` y `redis` se hablan** porque comparten red. Lo harían igual aunque `redis` **no** tuviera `ports:`.
3. El `ports:` de `redis` solo sirve para conectarte a Redis **desde tu PC**.

### 6.3 `ports:` en detalle

```yaml
    ports:
      - "80:80"
#          │  └── puerto DENTRO del contenedor (donde escucha nginx)
#          └───── puerto de TU PC (el que escribes en el navegador)
```

Formato: **`"PUERTO_DE_TU_PC:PUERTO_DEL_CONTENEDOR"`**, igual que `-p` en `docker run` ([módulo 02](02-comandos-basicos.md)). Tu comentario *"el primer puerto es el del host y el segundo es el del contenedor"* es **correcto** ✅.

Los dos números no tienen por qué ser iguales. Con `"8080:80"` abrirías `http://localhost:8080`, y dentro nginx seguiría escuchando en el `80`. Lo comprobé con una réplica de tu proyecto usando `"18081:80"`: `http://localhost:18081` devolvió `HTTP 200`.

Tus puertos:

- **`80:80`** funciona: `curl http://localhost` devuelve la página de bienvenida de nginx (`HTTP 200`).
- **`443:443`** está publicado, pero **nadie responde**: la configuración por defecto de la imagen `nginx` solo escucha en el **80** (`listen 80;`). El 443 es para HTTPS y necesita certificados y configuración extra. No hace daño, pero de momento no sirve.
- **`6379:6379`** solo hace falta si quieres usar Redis desde un programa de tu PC. Para que `ubuntu` use Redis **no** hace falta.

> ⚠️ Un puerto **de tu PC** solo lo puede usar **un contenedor a la vez**. Si otro contenedor ya tiene el `80`, `up` falla con `Bind for 0.0.0.0:80 failed: port is already allocated`. Lo comprobé con dos servicios en el mismo puerto.

### 6.4 `networks:` en detalle

#### a) Si no escribes `networks:`: la red `default`

Compose crea **una sola** red para **todo el proyecto**, llamada **`<proyecto>_default`** (`docker-curso_default`). A ella van **todos** los servicios que no tienen `networks:`. Por eso `ubuntu` y `redis` se ven sin que hayas escrito nada.

#### b) Las dos partes de `networks:`

`networks:` aparece en **dos sitios** del archivo, y cada uno hace una cosa:

```yaml
services:
  nginx:
    networks:            # ① DENTRO del servicio: "conecta ESTE servicio a estas redes"
      - docker-curso

networks:                # ② EN LA RAÍZ (sin sangría): "estas son las redes que usa el archivo"
  docker-curso:
    external: true
```

| Dónde | Qué hace | Parecido a... |
|-------|----------|---------------|
| ① Dentro de un servicio | Lista las redes a las que se conecta **ese** contenedor | `docker run --network ...` |
| ② En la raíz | **Declara** cada red y cómo es | `docker network create ...` |

Toda red que pongas en ① tiene que estar declarada en ②. La única excepción es `default`, que siempre existe.

#### c) `external: true`: usar una red que ya existe

La red `docker-curso` **la creaste tú** en el [módulo 07](07-redes.md) con `docker network create docker-curso`. Con `external: true` le dices a Compose:

> "Esta red **ya existe** fuera de este archivo. **No la crees ni la borres**: solo conecta los contenedores a ella."

- `docker compose down` borra la red `docker-curso_default`, pero **deja intacta** la red externa.
- Si la red externa **no existe**, `up` falla con `network docker-curso declared as external, but could not be found`. Solución: `docker network create docker-curso`.
- **¿Para qué sirve?** Para conectar contenedores de este proyecto con contenedores **de fuera** del proyecto: otros creados con `docker run --network docker-curso` u otro proyecto de Compose.

#### d) ⚠️ La regla que más confunde: `networks:` saca al servicio de `default`

> 🔑 Un servicio **sin** `networks:` va a `default`. Un servicio **con** `networks:` va **solo** a las redes de su lista y **deja de estar en `default`**.

Cuando escribiste esto en `nginx`:

```yaml
    networks:
      - docker-curso
```

Compose lo entiende como **"`nginx` va SOLO a `docker-curso`"**, no como "además de la de siempre". Por eso `nginx` quedó separado de `ubuntu` y `redis`.

**Solución:** si quieres que `nginx` esté en los dos sitios, pon **las dos** redes en su lista:

```yaml
  nginx:
    networks:
      - default          # el pasillo de ubuntu y redis
      - docker-curso     # el pasillo de los contenedores de fuera del proyecto
```

Luego aplica el cambio con `docker compose up -d`, que recrea `nginx`. Lo comprobé en la réplica: después del cambio, `ubuntu` encontró a `nginx` (`172.21.0.4  nginx`) y `nginx` encontró a `redis` (`172.21.0.3  redis`).

#### e) Qué nombre le pone Compose a cada red

| En la raíz escribes... | Red que existe en Docker | ¿La crea Compose? | ¿`down` la borra? |
|------------------------|--------------------------|-------------------|-------------------|
| *(nada)* | `docker-curso_default` | ✅ | ✅ |
| `docker-curso:` + `external: true` | `docker-curso` | ❌, ya debe existir | ❌ |
| `docker-curso:` sin `external` (o `external: false`) | **`docker-curso_docker-curso`**: le pone delante el nombre del proyecto | ✅ | ✅ |
| `fija:` + `name: mi-red-fija` | `mi-red-fija`, exactamente ese nombre | ✅ | ✅ |

Todo comprobado en proyectos de prueba. Por ejemplo, con `external: false` la red `prueba-ext` se creó como `redtest_prueba-ext`.

### 6.5 Tus comentarios del YAML, revisados

| Tu comentario | ¿Correcto? | Explicación |
|---------------|------------|-------------|
| *"ports es un mapeo de puertos, el primer puerto es el del host y el segundo es el del contenedor"* | ✅ Sí | Exacto: `HOST:CONTENEDOR` |
| *"aquí se manejan las redes, el contenedor tiene su propia red y el host tiene su propia red, para que se puedan comunicar se hace un mapeo de puertos"* | 🟡 A medias | Es verdad que el contenedor y tu PC están en redes separadas y que `ports:` abre una puerta entre ellos. Pero eso es **solo PC ↔ contenedor**. Las redes **entre contenedores** se manejan con `networks:`, no aquí |
| *"si no se define una red, docker-compose crea una red por defecto con el nombre del proyecto y el nombre del servicio"* | 🟡 A medias | Crea **una sola** red para todo el proyecto: `docker-curso_default`. No lleva el nombre del servicio y la comparten todos los servicios sin `networks:` |
| *"external significa que la red ya existe y no se va a crear una nueva red"* | ✅ Sí | Y tampoco la borra con `down` |
| *"si se pone false se va a crear una nueva red"* | 🟡 A medias | Sí, pero se llamaría `docker-curso_docker-curso`, no `docker-curso` |

Así quedaría tu archivo con los comentarios corregidos y `nginx` conectado a las dos redes (validado con `docker compose config`):

```yaml
services:
  ubuntu:
    image: ubuntu:latest
    container_name: ubuntu
    # equivale a -t: sin terminal, bash termina y el contenedor se apaga
    tty: true

  nginx:
    image: nginx
    container_name: nginx
    # ports = puertas de TU PC hacia el contenedor ("HOST:CONTENEDOR")
    # solo sirven para entrar desde fuera (navegador), NO para hablar entre contenedores
    ports:
      - "80:80"
      - "443:443"
    # networks = a qué redes se conecta este contenedor (para hablar con otros contenedores)
    # al escribir esta lista, nginx va SOLO a estas redes, por eso incluimos "default"
    networks:
      # la red del proyecto (docker-curso_default), donde están ubuntu y redis
      - default
      # la red externa declarada abajo
      - docker-curso

  redis:
    image: redis
    container_name: redis
    # solo hace falta para conectarse a Redis desde TU PC; ubuntu lo usa como redis:6379 sin esto
    ports:
      - "6379:6379"

# declaración de las redes que usan los servicios
# (la red "default" no se declara: Compose la crea siempre como <proyecto>_default)
networks:
  docker-curso:
    # la red ya existe (docker network create docker-curso): Compose no la crea ni la borra
    # sin external, Compose crearía otra red llamada docker-curso_docker-curso
    external: true
```

(Le quité `version: "3"` porque está obsoleto: ver "`version` está obsoleto" en la sección 3).

### 6.6 Pruébalo tú mismo

Ejecuta esto en la carpeta `docker-curso`. Las salidas son las que obtuve con la réplica de tu proyecto:

```bash
# 1) Tu PC → nginx: funciona gracias a ports:
curl -I http://localhost
# HTTP/1.1 200 OK

# 2) ubuntu → redis: misma red, se encuentran por nombre
docker compose exec ubuntu getent hosts redis
# 172.x.x.x       redis

# 3) ubuntu → nginx: red distinta, NO lo encuentra (no imprime nada)
docker compose exec ubuntu getent hosts nginx

# 4) Hablar con redis SIN usar ports: un contenedor temporal metido en la red del proyecto
docker run --rm --network docker-curso_default redis redis-cli -h redis ping
# PONG

# 5) Lo mismo desde la otra red: falla, porque redis no está en ese "pasillo"
docker run --rm --network docker-curso redis redis-cli -h redis ping
# Could not connect to Redis at redis:6379: Name or service not known
```

- **`getent hosts X`** significa "dime la IP de `X`". Si no imprime nada, ese nombre **no existe** en la red del contenedor.
- En el 4 y el 5, `--network` ([módulo 07](07-redes.md)) mete un contenedor temporal en una red concreta. `redis-cli -h redis ping` intenta conectarse al host `redis` y, si lo consigue, Redis responde `PONG`.

### 6.7 Resumen de puertos y redes

| Quiero... | Escribo |
|-----------|---------|
| Entrar a un contenedor **desde mi PC** | `ports: - "PUERTO_PC:PUERTO_CONTENEDOR"` |
| Que todos los servicios se vean entre sí (lo normal) | Nada: todos van a `<proyecto>_default` |
| Usar una red creada con `docker network create` | `networks:` en el servicio + `external: true` en la raíz |
| Que un servicio esté en esa red **y** vea a los demás | Su lista de `networks:` con la red **y** `- default` |
| Que Compose cree una red extra | `networks:` en el servicio + la red en la raíz, sin `external` (se llama `<proyecto>_<red>`) |
| Que Compose la cree con un nombre exacto | Lo anterior + `name: nombre` |

---

## 7. Equivalencias con todo lo aprendido

Cada flag de `docker run` tiene su clave en Compose. Este servicio usa casi todo lo visto en el curso:

```yaml
services:
  db:
    image: mysql
    container_name: mi-mysql
    # -p 3309:3306
    ports:
      - "3309:3306"
    # -e (módulo 05)
    environment:
      MYSQL_ROOT_PASSWORD: contraseña
      MYSQL_DATABASE: test
    # -v (módulo 06)
    volumes:
      - datos-mysql:/var/lib/mysql

  script:
    # construir la imagen con un Dockerfile (módulo 09) en vez de usar "image:"
    build:
      context: .
      dockerfile: Dockerfile.python

# los volúmenes con nombre se declaran aquí (como docker volume create)
volumes:
  datos-mysql:
```

| `docker run` | `docker-compose.yml` |
|--------------|----------------------|
| `IMAGEN` | `image: IMAGEN` |
| `--name X` | `container_name: X` |
| `-p 8080:80` | `ports: ["8080:80"]` |
| `-e VAR=valor` | `environment:` |
| `-v vol:/ruta` | `volumes:` (+ `volumes:` en la raíz para declararlo) |
| `--network red` | `networks:` en el servicio + en la raíz (ver [sección 6](#6-puertos-y-redes-en-docker-compose-)) |
| `docker network create red` | `networks: { red: }` en la raíz (Compose la crea) |
| `-t` / `-i` | `tty: true` / `stdin_open: true` |
| comando tras la imagen | `command:` (sustituye el `CMD`) |
| `--entrypoint` | `entrypoint:` |
| `docker build -f ... .` | `build: { context: ., dockerfile: ... }` |
| `-d` | `docker compose up -d` |

> 💡 Pon los puertos **entre comillas** (`"3309:3306"`). Sin ellas, YAML puede malinterpretar algunos números con `:`.

> 🚧 *Iremos ampliando este módulo a medida que avance el curso (volúmenes, `build`, `depends_on`...).*

---

## ⚠️ Errores comunes

| Error / síntoma | Causa | Solución |
|-----------------|-------|----------|
| `the attribute version is obsolete` | La línea `version:` ya no se usa | Bórrala (es solo un aviso) |
| `no configuration file provided: not found` | No estás en la carpeta del `docker-compose.yml` | `cd` a esa carpeta (o `docker compose -f ruta/archivo.yml ...`) |
| `yaml: line X: did not find expected key` / `mapping values are not allowed` | Sangría incorrecta, tabuladores o falta el espacio tras `:` | Revisa la sangría con espacios; usa `docker compose config` |
| `Conflict. The container name "/ubuntu" is already in use` | Ya existe un contenedor con ese `container_name` | `docker rm -f ubuntu` o cambia el nombre |
| El servicio `ubuntu` aparece `Exited (0)` | Falta `tty: true` | Añádelo (y `stdin_open: true` si quieres `-it`) |
| `docker-compose: command not found` | Es la versión antigua | Usa `docker compose` (con espacio) |
| `network X declared as external, but could not be found` | `external: true` pero la red no existe | `docker network create X` |
| `Bind for 0.0.0.0:80 failed: port is already allocated` | Otro contenedor ya usa ese puerto del host | Cambia el puerto del host (`"8080:80"`) o para el otro contenedor |
| Un servicio no encuentra a otro por nombre | Están en **redes distintas** (uno tiene `networks:` y ya no está en `default`) | Añade `- default` (o una red común) a su lista de `networks:` |

---

## ✅ Resumen

```bash
docker compose up -d          # crear y arrancar todo
docker compose ps             # ver los contenedores del proyecto
docker compose exec SERVICIO bash
docker compose logs -f SERVICIO
docker compose down           # borrar contenedores y red (-v también volúmenes)
```

- **Docker Compose** define varios contenedores en un archivo **`docker-compose.yml`** (YAML: sangría con espacios).
- Cada entrada de **`services:`** es un contenedor; sus claves equivalen a los flags de `docker run` (`image`, `container_name`, `tty`, `ports`, `environment`, `volumes`...).
- **`version:` está obsoleto**: se puede borrar.
- El proyecto se llama como la carpeta; Compose crea **una** red **`<proyecto>_default`** y los servicios **se encuentran por su nombre**.
- **`ports:`** = del host al contenedor. **`networks:`** = entre contenedores. Entre contenedores de la misma red no hace falta `ports:`.
- Un servicio **con `networks:`** sale de `default`: añade `- default` si también necesita ver a los demás.
- **`external: true`** = usar una red que ya existe (creada con `docker network create`). Compose no la crea ni la borra.
- El comando es **`docker compose`** (con espacio).
