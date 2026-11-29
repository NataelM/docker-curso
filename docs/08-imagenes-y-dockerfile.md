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
```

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

---

## 4. Construir (compilar) la imagen: `docker build`

```bash
docker build -t ubuntu-with-python .
```

| Parte | Qué significa |
|-------|---------------|
| `docker build` | "Construye una imagen" |
| `-t ubuntu-with-python` | `-t` = *tag*: el **nombre** que tendrá la imagen. Puedes añadir versión: `-t ubuntu-with-python:1.0` (sin versión → `latest`) |
| `.` | El **contexto de construcción**: la carpeta donde Docker busca el `Dockerfile` y los archivos que pueda necesitar. `.` = "la carpeta actual" |

> ⚠️ **¡No olvides el punto `.` final!** Es obligatorio. Por eso hay que ejecutar el comando **desde la carpeta donde está el Dockerfile**.

> 💡 Si el Dockerfile tiene otro nombre o está en otra carpeta: `docker build -t nombre -f ruta/MiDockerfile .`

### ¿Qué verás?

Docker ejecuta las instrucciones una a una y muestra el progreso:

```
[+] Building 45.2s (6/6) FINISHED
 => [internal] load build definition from Dockerfile
 => [1/2] FROM docker.io/library/ubuntu:18.04
 => [2/2] RUN apt-get update && apt-get install -y python3 curl nano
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

Una imagen está hecha de **capas** apiladas, una por instrucción:

```
┌──────────────────────────────────────┐
│ Capa 2: RUN apt-get install ...      │  ← lo que añadimos nosotros
├──────────────────────────────────────┤
│ Capa 1: FROM ubuntu:18.04            │  ← imagen base
└──────────────────────────────────────┘
```

- Si vuelves a ejecutar `docker build` **sin cambiar nada**, Docker reutiliza las capas guardadas (`CACHED`) y termina en segundos.
- Si cambias una instrucción, Docker **rehace esa capa y todas las de debajo**, pero reutiliza las de arriba.
- Ver las capas: `docker history ubuntu-with-python`

> 💡 Forzar una construcción desde cero: `docker build --no-cache -t ubuntu-with-python .`

---

## 6. Usar mi imagen

Se usa **igual que cualquier imagen** de Docker Hub:

```bash
# Crear un contenedor con mi imagen y entrar en él
docker run -it --name mi-python ubuntu-with-python bash

# Ya dentro del contenedor, comprobamos que todo está instalado:
root@...:/# python3 --version
root@...:/# curl --version
root@...:/# nano --version
root@...:/# exit
```

O sin entrar, con un contenedor de "usar y tirar":

```bash
docker run --rm ubuntu-with-python python3 -c "print('hola mundo')"
```

Y también le puedes aplicar todo lo aprendido: `-dit`, `-v`, `--network`, `-e`...

```bash
docker run -dit --name python-curso -v "$(pwd)":/app ubuntu-with-python
docker exec python-curso python3 /app/main.py     # ejecuta el main.py de este repo
# hola mundo
```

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
# 5. (Si cambias el Dockerfile) volver al paso 2
```

---

## 📌 Instrucciones del Dockerfile vistas hasta ahora

| Instrucción | Para qué sirve |
|-------------|----------------|
| `FROM imagen:versión` | Imagen base. Siempre la primera |
| `RUN comando` | Ejecuta un comando **al construir** la imagen; el resultado queda guardado en ella |
| `# texto` | Comentario |

> 🚧 *Este módulo se ampliará a medida que avance el curso (nuevas instrucciones del Dockerfile).*

---

## ✅ Resumen

- `Dockerfile` = receta. `docker build` = construir la imagen. `docker run` = crear contenedores con ella.
- `FROM` elige la base; `RUN` instala o configura cosas dentro de la imagen.
- `docker build -t nombre .` → **`-t`** pone el nombre, **`.`** es la carpeta de contexto.
- Cada instrucción es una capa; Docker usa caché para no repetir trabajo.

📝 **[Haz el quiz de este módulo](../quizzes/quiz-08-imagenes-dockerfile.md)**
