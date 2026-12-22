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
docker volume create | ls | inspect | rm | prune -a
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
    python3 curl nginx
# copia el contexto (mi carpeta) a /app de la imagen
COPY . /app
# "cd" permanente: el contenedor arranca en /app
WORKDIR /app
# qué se ejecuta al ARRANCAR el contenedor
# CMD ["nginx", "-g", "daemon off;"]
ENTRYPOINT ["nginx", "-g", "daemon off;"]
```

**`CMD` vs `ENTRYPOINT`** con `docker run IMAGEN ls -al`:

| | Se ejecuta | Cambiarlo |
|---|---|---|
| `CMD ["nginx","-g","daemon off;"]` | `ls -al` (**reemplaza** al CMD) | Escribe otro comando tras la imagen |
| `ENTRYPOINT ["nginx","-g","daemon off;"]` | `nginx -g "daemon off;" ls -al` (**se añade**) | `docker run --entrypoint ls IMAGEN -al` |

```bash
docker run --rm --entrypoint bash -it mi-imagen     # saltarse el ENTRYPOINT para entrar
docker image inspect --format '{{json .Config.Cmd}} {{json .Config.Entrypoint}}' mi-imagen   # ver CMD/ENTRYPOINT
```

```bash
docker run --rm mi-imagen python3 main.py      # gracias a WORKDIR, sin ruta completa
```

| Dockerfile | Para qué |
|------------|----------|
| `FROM` | Imagen base |
| `ENV NOMBRE=valor` | Variable en build **y** contenedor |
| `ARG NOMBRE=valor` | Variable **solo** en build |
| `RUN` | Comando al construir |
| `COPY origen destino` | PC → imagen (foto en el build) |
| `WORKDIR /ruta` | Carpeta de trabajo / de arranque |
| `CMD ["prog","arg"]` | Comando por defecto al arrancar (se reemplaza) |
| `ENTRYPOINT ["prog","arg"]` | Programa fijo al arrancar (los args se añaden; `--entrypoint` para cambiarlo) |

> ⚠️ En un Dockerfile, `#` solo es comentario **al principio de la línea**.

---

## 🐍 Dockerizar un script ([módulo 09](docs/09-dockerizar-script-python.md))

```bash
docker build -f Dockerfile.python -t ubuntu-with-python:v8 .   # -f = qué Dockerfile; . = contexto
docker run --rm ubuntu-with-python:v8                          # ejecuta el script y se borra al terminar
```

```dockerfile
FROM ubuntu
RUN apt-get update && apt-get install -y python3
COPY . /app
WORKDIR /app
# chmod +x = dar permiso de ejecución (la "x"), después del COPY; sin esto: "Permission denied"
RUN chmod +x entrypoint.sh
# forma shell: los argumentos de docker run se ignoran
ENTRYPOINT ./entrypoint.sh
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
| `-v` | `volumes:` |
| `-e VAR=valor` | `environment: ["VAR=valor"]` |
| `-t` / `-i` | `tty: true` / `stdin_open: true` |
| `--network red` | `networks: [red]` en el servicio + `networks:` en la raíz |

> 🔑 **`ports:` = tu PC → contenedor** (entrar desde el navegador). **`networks:` = contenedor ↔ contenedor** (estar en el mismo "pasillo"). Entre contenedores de la misma red **no** hace falta `ports:`.

> 💡 Red automática `<proyecto>_default`: los servicios se encuentran **por su nombre** (`redis`). Un servicio **con** `networks:` sale de `default`. Red nueva declarada en el archivo = `<proyecto>_<red>` (o `name:` para fijarlo). `version:` es obsoleto: bórralo. El comando es `docker compose` (con espacio).

### 💾 Volúmenes en Compose ([módulo 11](docs/11-volumenes-en-docker-compose.md))

```yaml
services:
  ubuntu:
    volumes:
      - "./main.py:/main.py"          # bind mount (administrado por ti): empieza por ./ o /
  mysql:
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

### 🔐 Variables de entorno en Compose ([módulo 12](docs/12-variables-de-entorno-en-docker-compose.md))

```yaml
services:
  mysql:
    environment:                                   # = los -e de docker run
      - MYSQL_ROOT_PASSWORD=${MYSQL_ROOT_PASSWORD}   # ${...} se rellena con el .env
```

```bash
# .env (junto al docker-compose.yml, en .gitignore)
MYSQL_ROOT_PASSWORD=tu_contraseña

docker compose config                            # ver el YAML con los ${...} ya sustituidos
docker exec mysql printenv MYSQL_ROOT_PASSWORD   # ver la variable dentro del contenedor
```

> 💡 Al contenedor solo llega lo que pones en `environment:`, no todo el `.env`. MySQL usa la contraseña **solo la primera vez** (con el volumen vacío); cambiarla después en el `.env` no cambia la de MySQL.

### 🧱 Stack: Python + MySQL + phpMyAdmin ([módulo 13](docs/13-stack-python-mysql-phpmyadmin.md))

```yaml
services:
  python:
    image: python
    tty: true                 # mantiene vivo python3
    volumes:
      - ".:/scripts"          # . = carpeta del docker-compose.yml (no donde estés en la terminal)
  phpadmin:
    image: phpmyadmin:latest
    depends_on:
      - mysql                 # arranca mysql ANTES (no espera a que esté listo)
    ports:
      - "8085:80"             # http://localhost:8085  (usuario root + contraseña del .env)
    environment:
      - PMA_HOST=mysql        # nombre del SERVICIO
      - PMA_PORT=3306         # puerto del CONTENEDOR, no el 3312
```

```bash
docker compose exec python python3 /scripts/main.py   # ejecutar un script de tu carpeta
docker compose up -d --remove-orphans                 # borrar contenedores de servicios que quitaste del archivo
uname -m                                              # tu procesador (aarch64 = linux/arm64/v8), para platform:
```

| | `Dockerfile` | `docker-compose.yml` |
|---|---|---|
| Describe | Cómo **fabricar una imagen** | Qué **contenedores** crear y cómo conectarlos |
| Produce | Una imagen | Contenedores + red + volúmenes |
| Comando | `docker build -t nombre .` | `docker compose up -d` |
| Actúa | Al construir | Al arrancar |
| Variables | `ENV` (dentro de la imagen) | `environment:` (al crear el contenedor) |
| Archivos | `COPY` (foto al construir) | `volumes:` bind (en vivo) |

### 🔨 Compose con `build` ([módulo 14](docs/14-compose-con-build.md))

```yaml
services:
  node:
    build:
      context: .                    # = el "." de docker build
      dockerfile: Dockerfile.node   # = -f Dockerfile.node   (si se llama Dockerfile: build: .)
```

```bash
docker compose up -d --build     # reconstruir tras cambiar código o Dockerfile (sin --build reutiliza la imagen vieja)
docker compose build             # solo construir
docker compose logs node         # salida del contenedor de tarea (Exited (0) es normal)
```

| Archivo | Contenido mínimo |
|---------|------------------|
| `index.js` | `console.log("Hola");` (vacío: no muestra nada) |
| `package.json` | `{}` (vacío: `npm install` falla con `EJSONPARSE`) |

> 💡 Imagen: `<proyecto>-<servicio>` (`docker-curso-node`). Contenedor: `<proyecto>-<servicio>-1`.



---

## ☸️ Kubernetes ([módulo 15](docs/15-kubernetes.md))

```bash
sudo kubectl get nodes               # máquinas del clúster (rpi5 → Ready)
sudo kubectl apply -f nginx-pod.yml  # crear lo que dice el archivo (created / unchanged)
sudo kubectl get pods                # Pods y su estado (READY 1/1, Running)
sudo kubectl describe pods/nginx-pod  # ficha y eventos de un Pod (kubectl describe --help: ejemplos)
sudo kubectl port-forward nginx-pod 8090:80   # http://localhost:8090 → puerto 80 del Pod (mientras esté abierto; Ctrl+C)
sudo kubectl exec -it nginx-pod -- bash       # terminal dentro del Pod (el -- es obligatorio; exit para salir)
sudo kubectl exec nginx-pod -- hostname       # un solo comando, sin -it
sudo kubectl delete pod nginx-pod-1           # borrar un Pod por nombre
sudo kubectl delete -f nginx-pod.yml          # borrar lo que dice el archivo (inverso de apply -f)
```

| | `Dockerfile` | Docker Compose | Kubernetes |
|---|---|---|---|
| Es... | Receta de **una imagen** | **Conjunto de servicios** | Organiza **Pods** en un clúster |
| Crear | `docker build -t x .` | `docker compose up -d` | `kubectl apply -f x.yml` |
| Ver | `docker images` | `docker compose ps` | `kubectl get pods` |
| Puerto | — | `ports: "8080:80"` | `kubectl port-forward POD 8080:80` |
| Terminal | — | `docker compose exec SERVICIO bash` | `kubectl exec -it POD -- bash` |
| Borrar | `docker rmi` | `docker compose down` | `kubectl delete pod POD` / `delete -f x.yml` |

```yaml
apiVersion: v1
kind: Pod                 # tipo de recurso
metadata:
  name: nginx-pod-1       # nombre del Pod
spec:
  containers:
    - name: nginx-pod     # nombre del contenedor
      image: nginx
```

> 💡 **Nodo** = máquina del clúster. **Pod** = unidad mínima de Kubernetes, con uno o varios contenedores. k3s usa containerd: sus contenedores no salen en `docker ps`. `sudo` porque `/etc/rancher/k3s/k3s.yaml` solo lo lee root.
---

## ⚠️ Errores comunes

| Error / síntoma | Causa | Solución |
|-----------------|-------|----------|
| `port is already allocated` | Puerto de tu PC ocupado | Cambia el número de la izquierda en `-p` |
| `Conflict. The container name ... is already in use` | Existe un contenedor con ese nombre (quizá detenido) | `docker rm -f NOMBRE` |
| El contenedor ubuntu se apaga solo | No tiene un proceso que se quede vivo | Usa `-dit` |
| MySQL se detiene al arrancar | Falta `MYSQL_ROOT_PASSWORD` o está en minúsculas | Revisa `docker logs` |
| `docker build` pide un argumento | Falta el `.` final | `docker build -t nombre .` |
| Cambié `main.py` pero el contenedor ejecuta la versión vieja | `COPY` hizo la foto en el build anterior | Reconstruye con `docker build` |
| `COPY failed: ... not found` | El archivo no está dentro del contexto | Ponlo dentro de la carpeta del build |
| Construí la `v4` pero `docker run mi-imagen` usa la versión vieja | Sin etiqueta se usa `:latest`, que **no** se actualiza sola | `docker run mi-imagen:v4` o `docker tag mi-imagen:v4 mi-imagen:latest` |
| Variable del `ARG` vacía dentro del contenedor | `ARG` solo existe durante el build | Usa `ENV` si la necesitas al ejecutar |
| El build se queda colgado preguntando la zona horaria, el país, etc. | Un paquete de apt pide datos | `ENV DEBIAN_FRONTEND=noninteractive` |
| `nginx: invalid option: "ls"` | La imagen tiene `ENTRYPOINT`: tu comando se añadió como argumento | `docker run --entrypoint ls IMAGEN -al` o `docker exec` |
| Mi imagen de nginx no arranca nginx al pasarle un comando | Tu comando **reemplazó** al `CMD` | No pongas nada después de la imagen |
| El contenedor de un servicio se apaga solo | El servicio se fue a segundo plano (modo daemon) | Ejecútalo en primer plano: `nginx -g "daemon off;"` |
| `$VARIABLE` sale tal cual en `CMD [...]` | La forma exec no usa shell | Forma shell o `["sh", "-c", "echo $VARIABLE"]` |
| `python3: can't open file 'main.py'` | No estás en la carpeta correcta | Usa `WORKDIR /app` o la ruta completa `/app/main.py` |
| `docker: unknown command` | Errores típicos: `docker ls`, `docker volumen`, `-IT` | `docker ps`, `docker volume`, `-it` |
| `open Dockerfile: no such file or directory` | El Dockerfile tiene otro nombre | `docker build -f Dockerfile.python ...` |
| `/bin/sh: 1: ./entrypoint.sh: Permission denied` | El script no es ejecutable | `RUN chmod +x entrypoint.sh`, después del `COPY` |
| Contenedor de un script en `Exited (0)` | Terminó su trabajo: es lo normal | Usa `--rm`; mira la salida con `docker logs` |
| `the attribute version is obsolete` | `version:` ya no se usa en Compose | Borra esa línea |
| `no configuration file provided: not found` | No hay `docker-compose.yml` en la carpeta (ni en las de arriba) | `cd` a la carpeta del proyecto |
| `yaml: ... did not find expected key` | Sangría mal o tabuladores en el YAML | Solo espacios; `docker compose config` |
| `network X declared as external, but could not be found` | `external: true` y la red no existe | `docker network create X` |
| Un servicio no encuentra a otro por nombre | Están en redes distintas (`networks:` lo sacó de `default`) | Añade `- default` o una red común |
| `refers to undefined volume X` | Volumen usado pero no declarado en la raíz | `volumes: X:` al final del archivo |
| `The "X" variable is not set. Defaulting to a blank string.` | Compose no encuentra `X` en el `.env` | `.env` junto al `docker-compose.yml`, nombre idéntico |
| `error loading config file "/etc/rancher/k3s/k3s.yaml": ... permission denied` | `kubectl` sin `sudo` en k3s | `sudo kubectl ...` |
| `exec [POD] [COMMAND] is not supported anymore` | Falta `--` en `kubectl exec` | `kubectl exec -it POD -- bash` |
| `port-forward` no carga desde otro equipo | Solo escucha en `localhost` | Ábrelo desde la propia máquina |
| `npm error code EJSONPARSE` / `enoent ... package.json` | `package.json` vacío o inexistente | Escribe al menos `{}` |
| Cambié el código y Compose ejecuta la versión vieja | Reutilizó la imagen ya construida | `docker compose up -d --build` |
| `Found orphan containers (...)` | Quitaste servicios del archivo; sus contenedores siguen | `docker compose up -d --remove-orphans` |
| phpMyAdmin no conecta a MySQL | `PMA_HOST=localhost` o `PMA_PORT=3312` | `PMA_HOST=mysql`, `PMA_PORT=3306` |
| `exec format error` al arrancar una imagen | `platform` de otro procesador | Quita `platform` o pon el tuyo (`uname -m`) |
| `Access denied for user 'root'` tras cambiar el `.env` | MySQL guardó la contraseña antigua en el volumen | Usa la antigua (o `down -v`, perdiendo los datos) |
| `external volume "X" not found` | `external: true` y el volumen no existe | `docker volume create X` |
| Carpeta vacía de root con nombre de archivo en el proyecto | Ruta del bind mount mal escrita | Corrige la ruta; `sudo rm -r` la carpeta |
