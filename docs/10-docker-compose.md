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

> 💡 Los puertos (`ports:`) y las redes (`networks:`) se explican en la [sección 6](#6-redes-en-docker-compose-).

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
> ⚠️ Esto vale para los servicios que **no** tienen `networks:`. En cuanto un servicio lleva su propio `networks:`, deja de estar en `_default` (ver [sección 6](#6-redes-en-docker-compose-)).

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

## 6. Redes en Docker Compose 🌐

Repaso rápido del [módulo 07](07-redes.md): una **red** es como un "cuarto" donde los contenedores se pueden hablar. Los que están en el **mismo cuarto** se encuentran por su nombre; los que están en cuartos distintos **no se ven**.

### 6.1 `ports:` NO es lo mismo que `networks:`

Son dos cosas distintas, y en tus comentarios están un poco mezcladas:

| | `ports:` | `networks:` |
|---|---|---|
| ¿Para qué? | Que **tu PC** (o tu navegador) entre al contenedor | Que **los contenedores** se hablen **entre ellos** |
| Ejemplo | `http://localhost:80` abre el nginx | Desde `ubuntu`, conectarse a `redis:6379` |
| Equivale a | `-p 80:80` | `--network docker-curso` |

> ⚠️ **Ojo con tu comentario** *"para que se puedan comunicar se hace un mapeo de puertos"*: el mapeo de puertos es para comunicar **el host con el contenedor**. Entre contenedores de la **misma red** **no hace falta `ports:`**: se hablan directamente por el puerto interno. `ubuntu` puede usar `redis:6379` aunque quites el `ports:` de redis.
>
> Publica un puerto solo si necesitas entrar **desde fuera** (navegador, una app de tu PC...).

Tus puertos ahora mismo:

```bash
docker port nginx
# 80/tcp -> 0.0.0.0:80
# 443/tcp -> 0.0.0.0:443
```

- **`80:80`** funciona: `curl http://localhost` devuelve la página de bienvenida de nginx (`HTTP 200`).
- **`443:443`** está publicado, pero **nadie responde**: la configuración por defecto de la imagen `nginx` solo escucha en el **80** (`listen 80;`). El 443 es para HTTPS y necesita certificados y configuración extra. No hace daño, pero de momento no sirve.

> ⚠️ Un puerto del **host** solo lo puede usar **un contenedor a la vez**. Si otro contenedor ya tiene el `80`, `up` falla con `Bind for 0.0.0.0:80 failed: port is already allocated`. Lo comprobé con dos servicios en el mismo puerto.

### 6.2 Las dos partes de `networks:`

`networks:` aparece en **dos sitios** del archivo, y cada uno hace una cosa:

```yaml
services:
  nginx:
    networks:            # ① DENTRO del servicio: "conecta ESTE servicio a..."
      - docker-curso

networks:                # ② EN LA RAÍZ (sin sangría): "estas son las redes del archivo"
  docker-curso:
    external: true
```

| Dónde | Qué hace | Parecido a... |
|-------|----------|---------------|
| ① Dentro de un servicio | Lista las redes a las que se conecta ese contenedor | `docker run --network ...` |
| ② En la raíz | **Declara** cada red y cómo es | `docker network create ...` |

Toda red que uses en ① tiene que estar declarada en ②. La única excepción es `default`.

### 6.3 `external: true`: usar una red que ya existe

La red `docker-curso` **la creaste tú** en el [módulo 07](07-redes.md) con `docker network create docker-curso`. Con `external: true` le dices a Compose:

> "Esta red **ya existe** fuera de este archivo. **No la crees ni la borres**: solo conecta los contenedores a ella."

Lo comprobé en un proyecto de prueba:

- `docker compose down` borra las redes del proyecto, pero **deja intacta la red externa**.
- Si la red externa **no existe**, `up` falla:
  ```
  network docker-curso declared as external, but could not be found
  ```
  Solución: `docker network create docker-curso`.

**¿Para qué sirve?** Para conectar contenedores de este proyecto con contenedores que **no** son de este proyecto: otros creados con `docker run --network docker-curso` u otro proyecto de Compose.

> ⚠️ **Ojo con tu comentario** *"si se pone false se va a crear una nueva red"*: es correcto, pero la red nueva **no** se llama `docker-curso`. Compose le pone delante el nombre del proyecto: **`docker-curso_docker-curso`**. Lo comprobé: con `external: false`, la red `prueba-ext` se creó como `redtest_prueba-ext`.
>
> Además, `external: false` es el **valor por defecto**, así que no hace falta escribirlo. Si quieres que Compose cree la red con un nombre exacto, usa `name:`:
> ```yaml
> networks:
>   fija:
>     name: mi-red-fija     # se crea como "mi-red-fija", sin prefijo
> ```

### 6.4 ⭐ Qué redes tiene cada servicio (lo más importante)

> ⚠️ **Ojo con tu comentario** *"si no se define una red, docker-compose crea una red por defecto con el nombre del proyecto y el nombre del servicio"*: Compose crea **una sola** red para **todo el proyecto**, no una por servicio. Se llama **`<proyecto>_default`** (`docker-curso_default`), sin el nombre del servicio, y a ella van **todos** los servicios que no tienen `networks:`.

La regla clave:

> 🔑 Un servicio **sin** `networks:` va a `default`. Un servicio **con** `networks:` va **solo** a las redes de su lista y **deja de estar en `default`**.

Así está tu proyecto **ahora mismo** (comprobado con `docker network inspect`):

```
┌───── red docker-curso_default ─────┐      ┌──── red docker-curso (externa) ────┐
│                                    │      │                                    │
│   ubuntu  ◄────────►  redis        │  ✖   │   nginx                            │
│                                    │      │                                    │
└────────────────────────────────────┘      └────────────────────────────────────┘
```

```bash
docker network inspect docker-curso_default --format '{{range .Containers}}{{.Name}} {{end}}'
# ubuntu redis
docker network inspect docker-curso --format '{{range .Containers}}{{.Name}} {{end}}'
# nginx
```

**Consecuencia:** `ubuntu` y `redis` se ven entre sí, pero **ninguno de los dos puede hablar con `nginx`**, ni por nombre ni por IP. Están en cuartos distintos.

Lo comprobé en un proyecto de prueba con 4 servicios alpine:

| Servicio | `networks:` en el archivo | Redes reales | ¿A quién encuentra por nombre? |
|----------|---------------------------|--------------|--------------------------------|
| `normal` | *(nada)* | `redtest_default` | solo a `ambas` |
| `solo-ext` | `- prueba-ext` | `prueba-ext` | solo a `ambas` |
| `ambas` | `- default` y `- prueba-ext` | las dos | a todos los de las dos redes |
| `propia` | `- interna` (sin `external`) | `redtest_interna` | a nadie (está sola) |

Desde `normal`: `solo-ext: NO resuelve`. Y por IP tampoco: un `ping` dio `100% packet loss`.

**Si quieres que `nginx` esté en las dos redes**, añade `default` a su lista, como el servicio `ambas` de la prueba:

```yaml
  nginx:
    networks:
      - default          # para ver a ubuntu y redis
      - docker-curso     # para ver a los contenedores de fuera del proyecto
```

`default` no hace falta declararla en la raíz: siempre existe. Luego aplica el cambio con `docker compose up -d`, que recrea `nginx`.

### 6.5 Resumen de redes

| Quiero... | Escribo |
|-----------|---------|
| Que todos los servicios se vean (lo normal) | Nada: todos van a `<proyecto>_default` |
| Usar una red creada con `docker network create` | `networks:` en el servicio + `external: true` en la raíz |
| Que Compose cree una red extra | `networks:` en el servicio + la red en la raíz, sin `external` (se llama `<proyecto>_<red>`) |
| Que Compose la cree con un nombre exacto | Lo anterior + `name: nombre` |
| Que un servicio esté en varias redes | Lista con todas, incluida `- default` si la necesita |
| Que mi PC entre al contenedor | `ports: - "HOST:CONTENEDOR"` |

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
| `--network red` | `networks:` en el servicio + en la raíz (ver [sección 6](#6-redes-en-docker-compose-)) |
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
