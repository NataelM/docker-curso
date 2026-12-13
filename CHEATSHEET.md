# ⚡ Cheatsheet de Docker

Resumen rápido de todos los comandos del curso. [⬅ Índice](README.md)

> **Regla universal:** en `-p` y `-v` siempre es **`AFUERA:ADENTRO`** (tu PC : contenedor).

---

## 🏃 Contenedores ([módulo 02](docs/02-comandos-basicos.md))

```bash
docker run IMAGEN                              # crear + arrancar
docker run -d -p 8080:80 --name web nginx      # segundo plano, puerto, nombre
docker run -dit --name u ubuntu                # mantener vivo un contenedor sin servicio
docker run --rm IMAGEN COMANDO                 # se borra solo al terminar

docker ps                                      # contenedores corriendo
docker ps -a                                   # todos (también detenidos)
docker stop | start | restart NOMBRE
docker rm NOMBRE                               # borrar (detenido)
docker rm -f NOMBRE                            # forzar borrado
docker container prune                         # borrar todos los detenidos
```

| Flag de `run` | Significado |
|---------------|-------------|
| `-d` | Segundo plano (*detached*) |
| `-p PC:CONT` | Publicar puerto |
| `--name X` | Nombre del contenedor |
| `-i` / `-t` | Entrada abierta / terminal |
| `-e VAR=valor` | Variable de entorno |
| `-v ORIGEN:DESTINO` | Volumen |
| `--network RED` | Red |
| `--rm` | Borrar al terminar |

## 🔧 Interactuar ([módulo 03](docs/03-interactuar-con-contenedores.md))

```bash
docker exec NOMBRE ls                          # un comando dentro
docker exec -it NOMBRE bash                    # entrar (sh en alpine)
```

## 🔍 Diagnóstico ([módulo 04](docs/04-puertos-logs-inspect.md))

```bash
docker container port NOMBRE                   # puertos publicados
docker logs NOMBRE                             # logs
docker logs -f --tail 20 NOMBRE                # en vivo, últimas 20 líneas
docker inspect NOMBRE                          # toda la configuración (JSON)
docker inspect --format '{{.State.Status}}' NOMBRE
```

## 🔐 Variables de entorno ([módulo 05](docs/05-variables-de-entorno.md))

```bash
docker run -d -p 3309:3306 --name mi-mysql \
  -e MYSQL_ROOT_PASSWORD=contraseña -e MYSQL_DATABASE=test mysql
```

## 💾 Volúmenes ([módulo 06](docs/06-volumenes.md))

```bash
docker volume create | ls | inspect | rm | prune
docker run -v docker-curso:/docker-curso ...   # volumen de Docker (nombre)
docker run -v "$(pwd)/carpeta":/carpeta ...    # bind mount (ruta de mi PC)
docker run -v docker-curso:/var/lib/mysql ... mysql   # MySQL con datos persistentes
```

## 🌐 Redes ([módulo 07](docs/07-redes.md))

```bash
docker network ls | create | inspect | rm | prune
docker network create docker-curso
docker run -dit --network docker-curso --name a ubuntu
docker network connect docker-curso CONTENEDOR
```

| Driver | Resumen |
|--------|---------|
| `bridge` | Red privada (por defecto). Por nombre solo en redes propias |
| `host` | Usa la red del PC, sin `-p` |
| `none` (`null`) | Sin red |

## 🏗️ Imágenes y Dockerfile ([módulo 08](docs/08-imagenes-y-dockerfile.md))

```bash
docker images                                  # listar imágenes
docker pull ubuntu:18.04                       # descargar
docker build -t mi-imagen .                    # construir (¡el punto!)
docker build -t mi-imagen:v4 .                 # con versión (etiqueta)
docker build -t mi-imagen:v4 --build-arg="TEXT_EDITOR=vim" .   # dar valor a un ARG
docker build -t mi-imagen:v4 -t mi-imagen:latest .             # dos etiquetas a la vez
docker tag mi-imagen:v4 mi-imagen:latest       # poner otra etiqueta a una imagen existente
docker history mi-imagen                       # ver capas
docker rmi mi-imagen                           # borrar imagen
```

```dockerfile
# imagen base (siempre primero)
FROM ubuntu:18.04
# ENV: se queda en la imagen y en el contenedor (cambiar con docker run -e)
ENV DEBIAN_FRONTEND=noninteractive
ENV VERSION=1.0.0
# ARG: solo durante el build (cambiar con docker build --build-arg)
ARG TEXT_EDITOR=nano
# se ejecuta al construir; lo que cambia poco va antes; variables con $
RUN apt-get update && apt-get install -y \
    python3 curl $TEXT_EDITOR
# copia el contexto (mi carpeta) a /app de la imagen
COPY . /app
# "cd" permanente: el contenedor arranca en /app
WORKDIR /app
# qué se ejecuta al ARRANCAR el contenedor (elige uno, o combínalos)
# CMD ["nginx", "-g", "daemon off;"]
ENTRYPOINT ["nginx", "-g", "daemon off;"]
```

**`CMD` vs `ENTRYPOINT`** con `docker run IMAGEN ls -al`:

| | Se ejecuta | Cambiarlo |
|---|---|---|
| `CMD ["nginx","-g","daemon off;"]` | `ls -al` (**reemplaza** al CMD) | Escribe otro comando tras la imagen |
| `ENTRYPOINT ["nginx","-g","daemon off;"]` | `nginx -g "daemon off;" ls -al` (**se añade**) | `docker run --entrypoint ls IMAGEN -al` |
| `ENTRYPOINT ["nginx"]` + `CMD ["-g","daemon off;"]` | `nginx ls -al` (CMD = args por defecto) | Args tras la imagen reemplazan al CMD |

```bash
docker run --rm --entrypoint bash -it mi-imagen     # saltarse el ENTRYPOINT para entrar
docker image inspect --format '{{json .Config.Cmd}} {{json .Config.Entrypoint}}' mi-imagen   # ver CMD/ENTRYPOINT
```

```bash
docker run --rm mi-imagen python3 main.py      # gracias a WORKDIR, sin ruta completa
docker run --rm -v "$(pwd)":/app mi-imagen python3 main.py   # usar mis archivos actuales sin reconstruir
```

| Dockerfile | Para qué |
|------------|----------|
| `FROM` | Imagen base |
| `ENV NOMBRE=valor` | Variable en build **y** contenedor |
| `ARG NOMBRE=valor` | Variable **solo** en build (no para contraseñas: sale en `docker history`) |
| `RUN` | Comando al construir |
| `COPY origen destino` | PC → imagen (foto en el build) |
| `WORKDIR /ruta` | Carpeta de trabajo / de arranque |
| `CMD ["prog","arg"]` | Comando por defecto al arrancar (se reemplaza) |
| `ENTRYPOINT ["prog","arg"]` | Programa fijo al arrancar (los args se añaden; `--entrypoint` para cambiarlo) |
| `.dockerignore` | Archivos que `COPY` ignora (`.git`, `.env`...) |

> ⚠️ En un Dockerfile, `#` solo es comentario **al principio de la línea**.

---

## 🐍 Dockerizar un script ([módulo 09](docs/09-dockerizar-script-python.md))

```bash
docker build -f Dockerfile.python -t ubuntu-with-python:v8 .   # -f = qué Dockerfile; . = contexto
docker run --rm ubuntu-with-python:v8                          # ejecuta el script y se borra al terminar
```

```dockerfile
FROM ubuntu:24.04
RUN apt-get update && apt-get install -y python3
WORKDIR /app
COPY . .
# chmod +x = dar permiso de ejecución (la "x"); sin esto: "permission denied"
RUN chmod +x entrypoint.sh
# forma exec: el script necesita "#!/bin/sh" en la 1.ª línea; recibe args en "$@"
ENTRYPOINT ["./entrypoint.sh"]
```

---

## 🧩 Docker Compose ([módulo 10](docs/10-docker-compose.md))

```bash
docker compose up -d                  # crear y arrancar todo (en la carpeta del .yml)
docker compose ps                     # contenedores del proyecto (-a: también detenidos)
docker compose exec SERVICIO bash     # entrar (usa el nombre del SERVICIO)
docker compose logs -f SERVICIO       # logs en vivo
docker compose stop | start | restart
docker compose down                   # borrar contenedores + red (-v: también volúmenes)
docker compose config                 # validar el YAML
docker compose ls                     # todos los proyectos
```

```yaml
services:
  ubuntu:
    image: ubuntu:latest
    container_name: ubuntu
    tty: true
  nginx:
    image: nginx
    ports:
      - "80:80"            # HOST:CONTENEDOR (para entrar desde tu PC)
    networks:
      - default            # sin esto, nginx deja de ver a ubuntu/redis
      - docker-curso
  redis:
    image: redis

networks:
  docker-curso:
    external: true         # ya existe (docker network create); Compose no la crea ni la borra
```

| `docker run` | Compose |
|--------------|---------|
| `--name` | `container_name:` |
| `-p 8080:80` | `ports: ["8080:80"]` |
| `-e` | `environment:` |
| `-v` | `volumes:` |
| `-t` / `-i` | `tty: true` / `stdin_open: true` |
| `--network red` | `networks: [red]` en el servicio + `networks:` en la raíz |
| `docker build -f X .` | `build: {context: ., dockerfile: X}` |

> 🔑 **`ports:` = tu PC → contenedor** (entrar desde el navegador). **`networks:` = contenedor ↔ contenedor** (estar en el mismo "pasillo"). Entre contenedores de la misma red **no** hace falta `ports:`.

> 💡 Red automática `<proyecto>_default`: los servicios se encuentran **por su nombre** (`redis`). Un servicio **con** `networks:` sale de `default`. Red nueva declarada en el archivo = `<proyecto>_<red>` (o `name:` para fijarlo). `version:` es obsoleto: bórralo. El comando es `docker compose` (con espacio).

### 💾 Volúmenes en Compose ([módulo 11](docs/11-volumenes-en-docker-compose.md))

```yaml
services:
  ubuntu:
    volumes:
      - "./main.py:/main.py"          # bind mount (administrado por ti): empieza por ./ o /
  mysql:
    environment:
      MYSQL_ROOT_PASSWORD: ${MYSQL_ROOT_PASSWORD}   # sale del archivo .env (no se sube a git)
    volumes:
      - "db-data:/var/lib/mysql"      # volumen de Docker: un NOMBRE → declararlo abajo
volumes:
  db-data:                            # se crea como <proyecto>_db-data
```

| Comando | Contenedores | Red default | Volúmenes con nombre |
|---------|--------------|-------------|----------------------|
| `docker compose stop` | se detienen | se queda | se quedan |
| `docker compose down` | se borran | se borra | ✅ **se quedan** |
| `docker compose down -v` | se borran | se borra | 🚨 **se borran** |

```bash
docker run --rm -v VOLUMEN:/datos:ro alpine ls -A /datos   # mirar dentro de un volumen
docker volume rm ID                                        # borrar un volumen anónimo huérfano
```

---

## ⚠️ Errores comunes

| Error / síntoma | Causa | Solución |
|-----------------|-------|----------|
| `port is already allocated` | Puerto de tu PC ocupado | Cambia el número de la izquierda en `-p` |
| `Conflict. The container name ... is already in use` | Existe un contenedor con ese nombre (quizá detenido) | `docker rm -f NOMBRE` |
| El contenedor ubuntu se apaga solo | No tiene un proceso que se quede vivo | Usa `-dit` |
| MySQL se detiene al arrancar | Falta `MYSQL_ROOT_PASSWORD` o está en minúsculas | Revisa `docker logs` |
| `docker build` pide un argumento | Falta el `.` final | `docker build -t nombre .` |
| Cambié `main.py` pero el contenedor ejecuta la versión vieja | `COPY` hizo la foto en el build anterior | Reconstruye con `docker build` (o monta `-v "$(pwd)":/app`) |
| `COPY failed: ... not found` | El archivo no está dentro del contexto (o está en `.dockerignore`) | Ponlo dentro de la carpeta del build |
| Construí la `v4` pero `docker run mi-imagen` usa la versión vieja | Sin etiqueta se usa `:latest`, que **no** se actualiza sola | `docker run mi-imagen:v4` o `docker tag mi-imagen:v4 mi-imagen:latest` |
| Variable del `ARG` vacía dentro del contenedor | `ARG` solo existe durante el build | Usa `ENV` si la necesitas al ejecutar |
| El build se queda colgado preguntando la zona horaria, el país, etc. | Un paquete de apt pide datos | `ENV` o `ARG DEBIAN_FRONTEND=noninteractive` |
| `nginx: invalid option: "ls"` | La imagen tiene `ENTRYPOINT`: tu comando se añadió como argumento | `docker run --entrypoint ls IMAGEN -al` o `docker exec` |
| Mi imagen de nginx no arranca nginx al pasarle un comando | Tu comando **reemplazó** al `CMD` | No pongas nada después de la imagen |
| El contenedor de un servicio se apaga solo | El servicio se fue a segundo plano (modo daemon) | Ejecútalo en primer plano: `nginx -g "daemon off;"` |
| `$VARIABLE` sale tal cual en `CMD [...]` | La forma exec no usa shell | Forma shell o `["sh", "-c", "echo $VARIABLE"]` |
| `python3: can't open file 'main.py'` | No estás en la carpeta correcta | Usa `WORKDIR /app` o la ruta completa `/app/main.py` |
| `docker: unknown command` | Errores típicos: `docker ls`, `docker volumen`, `-IT` | `docker ps`, `docker volume`, `-it` |
| `open Dockerfile: no such file or directory` | El Dockerfile tiene otro nombre | `docker build -f Dockerfile.python ...` |
| `exec: "./entrypoint.sh": permission denied` | El script no es ejecutable | `RUN chmod +x entrypoint.sh` |
| `/bin/sh: 1: ./entrypoint.sh: Permission denied` | Lo mismo, con `ENTRYPOINT` en forma shell | `RUN chmod +x entrypoint.sh`, después del `COPY` |
| `exec ./entrypoint.sh: exec format error` | `ENTRYPOINT ["..."]` y el script no tiene shebang | `#!/bin/sh` en la primera línea |
| Contenedor de un script en `Exited (0)` | Terminó su trabajo: es lo normal | Usa `--rm`; mira la salida con `docker logs` |
| `the attribute version is obsolete` | `version:` ya no se usa en Compose | Borra esa línea |
| `no configuration file provided: not found` | No hay `docker-compose.yml` en la carpeta (ni en las de arriba) | `cd` a la carpeta del proyecto |
| `yaml: ... did not find expected key` | Sangría mal o tabuladores en el YAML | Solo espacios; `docker compose config` |
| `network X declared as external, but could not be found` | `external: true` y la red no existe | `docker network create X` |
| `port is already allocated` | Ese puerto del host ya lo usa otro contenedor | Otro puerto de host (`"8080:80"`) |
| Un servicio no encuentra a otro por nombre | Están en redes distintas (`networks:` lo sacó de `default`) | Añade `- default` o una red común |
| `mysql` en `Exited (1)`: `password option is not specified` | MySQL sin contraseña | `environment: MYSQL_ROOT_PASSWORD` (mejor desde `.env`) |
| `refers to undefined volume X` | Volumen usado pero no declarado en la raíz | `volumes: X:` al final del archivo |
| `external volume "X" not found` | `external: true` y el volumen no existe | `docker volume create X` |
| Carpeta vacía de root con nombre de archivo en el proyecto | Ruta del bind mount mal escrita | Corrige la ruta; `sudo rm -r` la carpeta |
