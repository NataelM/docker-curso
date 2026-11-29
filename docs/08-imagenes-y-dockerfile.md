# 08 · Imágenes y Dockerfile

[⬅ Anterior: Redes](07-redes.md) · [Índice](../README.md)

---

## 🎯 Objetivo

Dejar de usar solo imágenes de otros y **crear tu propia imagen** con un `Dockerfile`.

---

## 1. Repaso: ¿qué es una imagen?

Una **imagen** es una plantilla de solo lectura que contiene un sistema de archivos (sistema operativo, programas, librerías, tu código...) y las instrucciones para arrancar. Los **contenedores** se crean a partir de ella.

Hasta ahora hemos usado imágenes de Docker Hub (`ubuntu`, `nginx`, `mysql`). Pero ¿y si necesito un ubuntu que **ya traiga** Python, curl y nano instalados? En lugar de instalarlos a mano en cada contenedor, **creo mi propia imagen**.

### Comandos para gestionar imágenes

| Comando | Qué hace |
|---------|----------|
| `docker images` (o `docker image ls`) | Lista las imágenes descargadas/creadas |
| `docker pull ubuntu:18.04` | Descarga una imagen sin crear contenedor |
| `docker image inspect IMAGEN` | Detalles de la imagen |
| `docker history IMAGEN` | Muestra las **capas** de la imagen y qué instrucción creó cada una |
| `docker rmi IMAGEN` (o `docker image rm`) | Borra una imagen (no debe haber contenedores usándola) |
| `docker image prune` | Borra imágenes sin etiqueta (`<none>`) |

### Nombre y etiqueta (tag)

```
ubuntu : 18.04
──────   ─────
nombre   etiqueta (versión)
```

Si no pones etiqueta, Docker usa `latest` (la última): `ubuntu` = `ubuntu:latest`.

---

## 2. ¿Qué es un Dockerfile?

Es un **archivo de texto** (se llama exactamente `Dockerfile`, sin extensión) con las **instrucciones paso a paso** para construir una imagen. Es la "receta".

```
 Dockerfile  ──── docker build ────►  Imagen  ──── docker run ────►  Contenedor
 (receta)         (cocinar)           (pastel       (servir)          (porción
                                       congelado)                     en el plato)
```

Cada instrucción tiene la forma:

```dockerfile
INSTRUCCIÓN argumentos
```

Las instrucciones se escriben en MAYÚSCULAS por convención, y las líneas que empiezan por `#` son **comentarios**.

> ⚠️ El `#` solo es comentario **al principio de la línea**. `FROM ubuntu:18.04 # base` **falla**: Docker cree que `#` y `base` son parte de la instrucción. Pon el comentario en su propia línea, como en nuestro Dockerfile.

---

## 3. Mi primer Dockerfile

Este es el [Dockerfile](../Dockerfile) del curso:

```dockerfile
# directiva para settear la imagen que
# quiero cargar [nombre_imagen]:[version]
# si no se pone version se asigna la ultima
FROM ubuntu:18.04

# directiva para ejecutar comandos dentro
# del contenedor (lista de instrucciones)
# la "\" es para dar un salto de linea
RUN apt-get update && apt-get install -y \
    python3 \
    curl \
    nano

# esta directiva permite copiar archivos desde
# el host al contenedor
# todo lo de la carpeta actual "." del host lo copia
# a /app del contenedor
COPY . /app

# definir un entorno de trabajo, lo que va después
# de esta directiva se ejecuta dentro de /app
# y cuando se ejecute el contenedor,
# nos colocará dentro de /app
WORKDIR /app
```

En resumen, esta receta dice:

1. **`FROM`**: parte de ubuntu 18.04.
2. **`RUN`**: instala python3, curl y nano.
3. **`COPY`**: mete en la imagen los archivos de mi proyecto (como `main.py`).
4. **`WORKDIR`**: usa `/app` como carpeta de trabajo.

### `FROM`: la imagen base

```dockerfile
FROM ubuntu:18.04
```

- **Siempre es la primera instrucción.** Indica sobre qué imagen construimos la nuestra.
- Formato `nombre:versión`. Sin versión → `latest`.
- Nuestra imagen será "ubuntu 18.04 + lo que añadamos después".

### `RUN`: ejecutar comandos durante la construcción

```dockerfile
RUN apt-get update && apt-get install -y \
    python3 \
    curl \
    nano
```

`RUN` ejecuta un comando **mientras se construye la imagen**, y el resultado (en este caso, los programas instalados) **queda guardado dentro de la imagen**.

Desglose del comando:

| Parte | Qué hace |
|-------|----------|
| `apt-get update` | Actualiza la lista de paquetes disponibles de ubuntu |
| `&&` | "Y luego, **si lo anterior salió bien**, ejecuta esto" |
| `apt-get install -y` | Instala paquetes. `-y` responde "sí" automáticamente (durante el build **nadie puede teclear "y"**; sin `-y` fallaría) |
| `python3 curl nano` | Los paquetes a instalar |
| `\` | **Continúa el comando en la línea siguiente.** Solo sirve para que se lea mejor; para Docker es una sola línea |

> 💡 **¿Por qué `update` e `install` en el mismo `RUN`?** Cada `RUN` crea una **capa** nueva en la imagen (ver sección 5). Si estuvieran separados, Docker podría reutilizar una capa vieja de `apt-get update` (caché) e intentar instalar con una lista de paquetes desactualizada. Juntarlos con `&&` es la buena práctica.

> ⚠️ `ubuntu:18.04` ya no recibe actualizaciones (fin de soporte). Para aprender está bien; para proyectos reales usa una versión actual, como `ubuntu:24.04`.

### `COPY`: copiar archivos de tu PC a la imagen

```dockerfile
COPY . /app
```

```bash
COPY ORIGEN DESTINO
```

| Parte | Qué es |
|-------|--------|
| **`.` (origen)** | Archivos de **tu PC** (el *host*). La ruta es **relativa al contexto de construcción**, es decir, al `.` que pones al final de `docker build`. Aquí `.` = "todo lo que hay en la carpeta del proyecto" |
| **`/app` (destino)** | Carpeta **dentro de la imagen** donde se guardan. Si no existe, Docker la crea |

```
     Tu PC (contexto del build)                Imagen
┌──────────────────────────────┐      ┌──────────────────────┐
│ docker-curso/                │      │ /app/                │
│  ├── Dockerfile              │ COPY │  ├── Dockerfile      │
│  ├── main.py                 ├─────►│  ├── main.py         │
│  ├── docs/                   │      │  ├── docs/           │
│  └── ...                     │      │  └── ...             │
└──────────────────────────────┘      └──────────────────────┘
```

Otros ejemplos:

```dockerfile
# copia un solo archivo
COPY main.py /app/
# copia una carpeta
COPY docs/ /app/docs/
# todo el contexto → al WORKDIR actual
COPY . .
```

> ⚠️ **COPY ≠ volumen.** `COPY` hace una **foto** de los archivos **en el momento del build**. Si después editas `main.py` en tu PC, la imagen **no se entera**: tienes que volver a ejecutar `docker build`. En cambio, un volumen (`-v`, [módulo 06](06-volumenes.md)) refleja los cambios **al instante**.
>
> | | `COPY` (Dockerfile) | `-v` (volumen / bind mount) |
> |---|---|---|
> | ¿Cuándo? | Al **construir** la imagen | Al **ejecutar** el contenedor |
> | Los archivos quedan... | **Dentro de la imagen** (viajan con ella) | **Fuera**, en tu PC o en un volumen |
> | Si edito el archivo en mi PC | Hay que reconstruir | Se ve al momento |
> | Uso típico | Empaquetar la app para distribuirla | Desarrollo y datos persistentes |

> ⚠️ **Solo puedes copiar archivos que estén dentro del contexto.** `COPY ../otro-proyecto /app` falla, porque Docker no puede salir de la carpeta que le diste con el `.` de `docker build`.

#### `.dockerignore`: lo que NO quieres copiar

`COPY . /app` copia **todo**, incluida la carpeta `.git`, los apuntes `docs/`, etc. Compruébalo:

```bash
docker run --rm ubuntu-with-python ls -a
# .  ..  .git  .gitignore  CHEATSHEET.md  Dockerfile  README.md  docs  main.py  nginx-pod.yml
```

Para excluir archivos, crea un archivo llamado **`.dockerignore`** junto al Dockerfile. Funciona igual que `.gitignore`:

```
# .dockerignore
.git
docs/
*.md
*.env
```

> 💡 Así la imagen pesa menos y no metes por accidente archivos privados, como contraseñas en un `.env`.

### `WORKDIR`: la carpeta de trabajo

```dockerfile
WORKDIR /app
```

Es como hacer **`cd /app`**, pero de forma permanente:

1. **Durante el build:** las instrucciones que van **después** (`RUN`, `COPY`...) se ejecutan dentro de `/app`.
2. **Al ejecutar el contenedor:** el contenedor **arranca dentro de `/app`**. También ahí se ejecutan los `docker exec` y `docker run ... comando`.
3. Si la carpeta no existe, **la crea**.

```bash
docker run --rm ubuntu-with-python pwd
# /app                ← ya no empieza en "/", sino en /app

docker run --rm ubuntu-with-python python3 main.py
# hola mundo          ← encuentra main.py sin poner la ruta completa
```

> 💡 **Sin `WORKDIR`** tendrías que escribir la ruta completa: `python3 /app/main.py`.

> 💡 Es muy común poner `WORKDIR` **antes** de `COPY`, y así copiar con `.` como destino:
> ```dockerfile
> WORKDIR /app
> # el segundo "." es el WORKDIR, o sea, /app
> COPY . .
> ```
> El resultado es el mismo que en nuestro Dockerfile.

> ⚠️ No uses `RUN cd /app` para cambiar de carpeta: cada `RUN` empieza de cero y el `cd` **no se conserva** en la siguiente instrucción. Para eso existe `WORKDIR`.

---

## 4. Construir (compilar) la imagen: `docker build`

```bash
docker build -t ubuntu-with-python .
```

| Parte | Qué significa |
|-------|---------------|
| `docker build` | "Construye una imagen" |
| `-t ubuntu-with-python` | `-t` = *tag*: el **nombre** que tendrá la imagen. Puedes añadir versión: `-t ubuntu-with-python:1.0` (sin versión → `latest`) |
| `.` | El **contexto de construcción**: la carpeta donde Docker busca el `Dockerfile` y los archivos que puede usar `COPY`. `.` = "la carpeta actual" |

> ⚠️ **¡No olvides el punto `.` final!** Es obligatorio. Por eso hay que ejecutar el comando **desde la carpeta donde está el Dockerfile**.

> 💡 Si el Dockerfile tiene otro nombre o está en otra carpeta: `docker build -t nombre -f ruta/MiDockerfile .`

### ¿Qué verás?

Docker ejecuta las instrucciones una a una y muestra el progreso:

```
[+] Building 45.2s (9/9) FINISHED
 => [internal] load build definition from Dockerfile
 => [internal] load .dockerignore
 => [1/4] FROM docker.io/library/ubuntu:18.04
 => [internal] load build context              ← envía los archivos de "." a Docker
 => [2/4] RUN apt-get update && apt-get install -y python3 curl nano
 => [3/4] COPY . /app
 => [4/4] WORKDIR /app
 => exporting to image
 => => naming to docker.io/library/ubuntu-with-python:latest
```

### Comprobar que la imagen existe

```bash
docker images
```

```
REPOSITORY           TAG       IMAGE ID       CREATED          SIZE
ubuntu-with-python   latest    1a2b3c4d5e6f   10 seconds ago   ...
ubuntu               18.04     ...            ...              ...
```

---

## 5. Capas y caché (por qué el segundo build es tan rápido)

Una imagen está hecha de **capas** apiladas, una por instrucción. Se construyen de abajo arriba:

```
┌──────────────────────────────────────┐
│ Capa 4: WORKDIR /app                 │  ← casi no pesa (solo un ajuste)
├──────────────────────────────────────┤
│ Capa 3: COPY . /app                  │  ← tus archivos (cambia a menudo)
├──────────────────────────────────────┤
│ Capa 2: RUN apt-get install ...      │  ← programas (~80 MB, cambia poco)
├──────────────────────────────────────┤
│ Capa 1: FROM ubuntu:18.04            │  ← imagen base
└──────────────────────────────────────┘
```

- Si vuelves a ejecutar `docker build` **sin cambiar nada**, Docker reutiliza las capas guardadas (`CACHED`) y termina en segundos.
- Si una capa cambia, Docker **la rehace junto con todas las que tiene encima**, pero reutiliza las de debajo.
- `COPY` es especial: Docker revisa **el contenido de los archivos**. Si cambias **cualquier archivo** del contexto (aunque sea `main.py`), la capa de `COPY` y las de encima se rehacen.
- Ver las capas y lo que pesa cada una: `docker history ubuntu-with-python`

> 💡 **¿Por qué el orden importa?** Ponemos lo que **cambia poco** (`RUN apt-get install`) **antes** de lo que **cambia mucho** (`COPY` del código). Así, al editar `main.py` solo se rehace `COPY`, que tarda un segundo, y no vuelve a instalarse todo. Si el `COPY` estuviera antes del `RUN`, **cada cambio de código reinstalaría python3, curl y nano**.

> 💡 Forzar una construcción desde cero: `docker build --no-cache -t ubuntu-with-python .`

---

## 6. Usar mi imagen

Se usa **igual que cualquier imagen** de Docker Hub:

```bash
# Crear un contenedor con mi imagen y entrar en él
docker run -it --name mi-python ubuntu-with-python bash

# Gracias a WORKDIR, ya estás DENTRO de /app:
root@...:/app# ls              ← main.py y el resto de archivos copiados
root@...:/app# python3 main.py
hola mundo
root@...:/app# python3 --version
root@...:/app# curl --version
root@...:/app# exit
```

O sin entrar, con un contenedor de "usar y tirar":

```bash
docker run --rm ubuntu-with-python python3 main.py
# hola mundo
```

Y también le puedes aplicar todo lo aprendido: `-dit`, `-v`, `--network`, `-e`...

```bash
docker run -dit --name python-curso ubuntu-with-python
docker exec python-curso python3 main.py     # exec también empieza en /app
# hola mundo
```

> 💡 **Recuerda:** si editas `main.py`, **reconstruye** la imagen (`docker build -t ubuntu-with-python .`) y crea un contenedor nuevo para ver el cambio.
>
> Mientras desarrollas, puedes "tapar" la carpeta copiada con un bind mount de tu PC. Así ves los cambios sin reconstruir:
> ```bash
> docker run --rm -v "$(pwd)":/app ubuntu-with-python python3 main.py
> ```
> El volumen montado en `/app` **oculta** lo que `COPY` metió en esa carpeta y muestra tus archivos actuales.

---

## 7. Flujo completo (para recordar)

```bash
# 1. Escribir el Dockerfile
# 2. Construir la imagen (desde la carpeta del Dockerfile)
docker build -t ubuntu-with-python .
# 3. Comprobar que existe
docker images
# 4. Crear un contenedor con ella
docker run -it ubuntu-with-python bash
docker run --rm ubuntu-with-python python3 main.py
# 5. Si cambias el Dockerfile O tus archivos (main.py...), vuelve al paso 2
```

---

## 📌 Instrucciones del Dockerfile vistas hasta ahora

| Instrucción | Para qué sirve |
|-------------|----------------|
| `FROM imagen:versión` | Imagen base. Siempre la primera |
| `RUN comando` | Ejecuta un comando **al construir** la imagen; el resultado queda guardado en ella |
| `COPY origen destino` | Copia archivos de tu PC (del contexto) a la imagen |
| `WORKDIR /ruta` | Carpeta de trabajo para las instrucciones siguientes y donde arranca el contenedor |
| `# texto` | Comentario |

Archivo relacionado: **`.dockerignore`**, la lista de archivos que `COPY` debe ignorar.

> 🚧 *Este módulo se ampliará a medida que avance el curso (nuevas instrucciones del Dockerfile).*

---

## ✅ Resumen

- `Dockerfile` = receta. `docker build` = construir la imagen. `docker run` = crear contenedores con ella.
- `FROM` elige la base; `RUN` instala o configura cosas dentro de la imagen.
- `COPY . /app` mete tus archivos en la imagen; es una **foto en el momento del build**, así que si los cambias hay que reconstruir.
- `WORKDIR /app` es un `cd` permanente: el contenedor arranca ahí.
- `.dockerignore` evita copiar lo que no hace falta (`.git`, `.env`...).
- `docker build -t nombre .` → **`-t`** pone el nombre, **`.`** es la carpeta de contexto.
- Cada instrucción es una capa con caché: pon lo que **cambia poco** (`RUN install`) **antes** de lo que **cambia mucho** (`COPY`).
