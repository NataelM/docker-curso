# 09 · Dockerizar un script de Python

[⬅ Anterior: Imágenes y Dockerfile](08-imagenes-y-dockerfile.md) · [Índice](../README.md) · [Siguiente: Docker Compose ➡](10-docker-compose.md)

---

## 🎯 Objetivo

**"Dockerizar"** significa empaquetar una aplicación en una imagen de Docker para que cualquiera pueda ejecutarla con un solo `docker run`, sin instalar nada más que Docker.

En esta lección dockerizamos el script [main.py](../main.py) y aprendemos a:

- Usar un **script de arranque** (`entrypoint.sh`).
- Tener **varios Dockerfiles** en el mismo proyecto y elegir cuál usar con **`docker build -f`**.

---

## 1. Los archivos del proyecto

```
docker-curso/
├── main.py              ← el script de Python que queremos ejecutar
├── entrypoint.sh        ← script de arranque: qué hacer al iniciar el contenedor
├── Dockerfile           ← el Dockerfile del módulo 08 (nginx)
└── Dockerfile.python    ← el Dockerfile NUEVO para el script de Python
```

### `main.py`

```python
print('hola mundo')
```

### `entrypoint.sh`

```sh
python3 /app/main.py
```

Es un **script de shell**: un archivo de texto con comandos de terminal que se ejecutan en orden. Aquí solo tiene uno: ejecutar `main.py` con Python.

> 💡 **¿Por qué un script y no poner directamente `python3 main.py` en el Dockerfile?** Porque así puedes hacer **varias cosas al arrancar** (preparar carpetas, esperar a una base de datos, mostrar mensajes...) y, si cambias lo que hace, el Dockerfile no se toca. Es un patrón muy común en imágenes reales. Por ejemplo, la imagen de MySQL usa `docker-entrypoint.sh`; lo verás con `docker ps` en la columna `COMMAND`.

### `Dockerfile.python`

```dockerfile
FROM ubuntu

RUN apt-get update && apt-get install -y \
    python3

COPY . /app

WORKDIR /app

RUN chmod +x entrypoint.sh

ENTRYPOINT ./entrypoint.sh
```

---

## 2. El Dockerfile, línea por línea

| Instrucción | Qué hace |
|-------------|----------|
| `FROM ubuntu` | Parte de ubuntu. **Sin etiqueta** → `ubuntu:latest` |
| `RUN apt-get update && apt-get install -y python3` | Instala Python 3 dentro de la imagen |
| `COPY . /app` | Copia el proyecto (incluidos `main.py` y `entrypoint.sh`) a `/app` |
| `WORKDIR /app` | A partir de aquí todo ocurre en `/app` |
| `RUN chmod +x entrypoint.sh` | Le da **permiso de ejecución** al script |
| `ENTRYPOINT ./entrypoint.sh` | Al arrancar el contenedor, ejecuta el script |

Todo esto ya lo vimos en el [módulo 08](08-imagenes-y-dockerfile.md). Lo nuevo es el `chmod` y el uso de un script como `ENTRYPOINT`.

### `RUN chmod +x entrypoint.sh`: permiso de ejecución

En Linux, un archivo solo se puede ejecutar como programa (`./archivo`) si tiene **permiso de ejecución** (la `x`). Mira tu archivo en el PC:

```bash
ls -l entrypoint.sh
# -rw-rw-r-- ... entrypoint.sh       ← no hay ninguna "x": NO es ejecutable
```

`COPY` copia el archivo **con los mismos permisos**, así que dentro de la imagen tampoco sería ejecutable. `chmod +x` le añade la `x`:

```bash
docker run --rm --entrypoint ls ubuntu-with-python:v8 -l entrypoint.sh
# -rwxrwxr-x ... entrypoint.sh       ← ahora sí tiene "x"
```

Sin ese `chmod`, el contenedor no arranca (lo comprobé con una imagen de prueba que usaba la forma exec):

```
exec: "./entrypoint.sh": permission denied
```

> 💡 Alternativas que verás por ahí:
> - Dar el permiso en tu PC antes del build: `chmod +x entrypoint.sh`. Git también guarda ese permiso.
> - Hacerlo en el propio `COPY`: `COPY --chmod=755 entrypoint.sh /app/`

### `./entrypoint.sh`: ¿por qué el `./`?

`./` significa **"en la carpeta actual"**. Como el `WORKDIR` es `/app`, `./entrypoint.sh` = `/app/entrypoint.sh`. Sin el `./`, Linux buscaría un programa llamado `entrypoint.sh` en las carpetas del sistema (`/usr/bin`...) y no lo encontraría.

---

## 3. ⭐ Construir con `docker build -f`

Hasta ahora el archivo se llamaba **`Dockerfile`**, y `docker build` lo encontraba solo. Ahora en la misma carpeta hay **dos**: `Dockerfile` (nginx) y `Dockerfile.python`. ¿Cómo le digo a Docker cuál usar?

```bash
docker build -f Dockerfile.python -t ubuntu-with-python:v8 .
```

| Parte | Qué significa |
|-------|---------------|
| `-f Dockerfile.python` | *file*: **qué receta** usar. Sin `-f`, Docker busca un archivo llamado exactamente `Dockerfile` |
| `-t ubuntu-with-python:v8` | Nombre y etiqueta de la imagen |
| `.` | El **contexto**: **de dónde salen los archivos** para `COPY` |

> 🔑 **No confundas `-f` con el `.`:**
> - `-f` = **la receta** (qué Dockerfile leer).
> - `.` = **los ingredientes** (qué carpeta se envía a Docker para que `COPY` pueda usarla).
>
> Son independientes. El Dockerfile puede estar en otra carpeta: `docker build -f docker/Dockerfile.python -t img .`

### ¿Qué pasa si olvido el `-f`?

```bash
docker build -t ubuntu-with-python:v8 .
```

Usa el `Dockerfile` normal (el de nginx), así que **construirías la imagen equivocada** sin darte cuenta. Y si en la carpeta no hubiera ningún `Dockerfile`:

```
ERROR: failed to build: failed to solve: failed to read dockerfile: open Dockerfile: no such file or directory
```

### Nombres para varios Dockerfiles

| Estilo | Ejemplo | Comentario |
|--------|---------|------------|
| `Dockerfile.algo` | `Dockerfile.python`, `Dockerfile.dev` | El que usamos en el curso |
| `algo.Dockerfile` | `python.Dockerfile` | También muy usado: el tipo de archivo se ve por la extensión |

Los dos funcionan igual con `-f`.

---

## 4. Ejecutar el script dockerizado

```bash
docker run --rm ubuntu-with-python:v8
# hola mundo
```

¡Eso es todo! Cualquiera con Docker puede ejecutar tu script **sin instalar Python**.

### ¿Por qué el contenedor se detiene enseguida?

```bash
docker run ubuntu-with-python:v8
docker ps -a
# ...  "/bin/sh -c ./entryp…"   Exited (0) 3 minutes ago
```

**Es lo normal y está bien.** Recuerda: *un contenedor vive mientras su proceso principal esté vivo* ([módulo 03](03-interactuar-con-contenedores.md)). El proceso principal es `entrypoint.sh`, que ejecuta `main.py`, imprime `hola mundo` y **termina**. `Exited (0)` significa "terminó **sin errores**" (cualquier número distinto de 0 indica un error).

| Tipo de contenedor | Proceso principal | ¿Se detiene solo? |
|--------------------|-------------------|-------------------|
| **Servicio** (nginx, MySQL) | Se queda esperando peticiones para siempre | ❌ No |
| **Script / tarea** (nuestro `main.py`) | Hace su trabajo y termina | ✅ Sí, al acabar (y es lo esperado) |

> 💡 Por eso con los scripts conviene usar **`--rm`**: el contenedor se borra solo al terminar y no se acumulan contenedores `Exited` en `docker ps -a`.

### Ver la salida de un contenedor que ya terminó

Si lo ejecutaste sin `--rm` o con `-d`, la salida se guarda en los logs:

```bash
docker run -d --name script-python ubuntu-with-python:v8
docker logs script-python
# hola mundo
```

---

## 5. Forma shell vs forma exec con un script

En el [módulo 08](08-imagenes-y-dockerfile.md) vimos que `ENTRYPOINT` se puede escribir de dos formas. Con un script, la diferencia se nota mucho.

### Nuestro Dockerfile usa la forma **shell**

```dockerfile
ENTRYPOINT ./entrypoint.sh
```

Docker lo convierte en:

```bash
docker image inspect --format '{{json .Config.Entrypoint}}' ubuntu-with-python:v8
# ["/bin/sh","-c","./entrypoint.sh"]
```

Consecuencia: **los argumentos de `docker run` se ignoran.**

```bash
docker run --rm ubuntu-with-python:v8 ls -al
# hola mundo           ← el "ls -al" se ignoró por completo
```

### Con la forma **exec**, el script necesita un *shebang*

```dockerfile
ENTRYPOINT ["./entrypoint.sh"]
```

Si cambias solo esa línea, el contenedor falla (lo comprobé con una imagen de prueba):

```
exec ./entrypoint.sh: exec format error
```

¿Por qué? En la forma exec, Docker ejecuta el archivo **directamente**, sin pasar por `/bin/sh`, y Linux no sabe qué tipo de archivo es. La solución es añadir un **shebang** en la **primera línea** del script:

```sh
#!/bin/sh
python3 /app/main.py
```

El **shebang** (`#!` + ruta de un programa) le dice a Linux **con qué programa ejecutar el archivo**. `#!/bin/sh` significa "ejecútame con la shell". Otros típicos: `#!/bin/bash`, `#!/usr/bin/env python3`.

> 💡 En la forma shell funcionaba sin shebang porque `/bin/sh -c` ya se encargaba de interpretarlo. Aun así, **pon siempre el shebang** en tus scripts: es una buena práctica y evita este error.

### Recibir argumentos en el script: `"$@"`

Con la forma exec + shebang, los argumentos de `docker run` **llegan al script**. Dentro se leen con `$@` ("todos los argumentos"):

```sh
#!/bin/sh
echo "argumentos: $@"
python3 /app/main.py
```

```bash
docker run --rm mi-imagen uno dos
# argumentos: uno dos
# hola mundo
```

| | Forma shell `ENTRYPOINT ./entrypoint.sh` | Forma exec `ENTRYPOINT ["./entrypoint.sh"]` |
|---|---|---|
| ¿Necesita shebang? | No (aunque es recomendable) | ✅ **Sí**, o da `exec format error` |
| Argumentos de `docker run` | ❌ Se ignoran | ✅ Llegan al script en `$@` |
| ¿Cuál usar? | Funciona para empezar | ✅ La recomendada |

---

## 6. Versión mejorada (buenas prácticas)

Así quedaría aplicando todo lo aprendido. Las mejoras van explicadas en los comentarios:

**`entrypoint.sh`**

```sh
#!/bin/sh
# el shebang de arriba permite usar la forma exec en el ENTRYPOINT
python3 /app/main.py "$@"
```

**`Dockerfile.python`**

```dockerfile
# versión fija: "ubuntu" a secas (latest) cambia con el tiempo
FROM ubuntu:24.04

# evita que apt se quede esperando respuestas
ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y \
    python3

WORKDIR /app
COPY . .

RUN chmod +x entrypoint.sh

# forma exec: recibe los argumentos de docker run
ENTRYPOINT ["./entrypoint.sh"]
```

Por qué cada mejora:

- **`FROM ubuntu:24.04` en lugar de `FROM ubuntu`.** Sin etiqueta usas `latest`, que **cambia con el tiempo**. Cuando construiste la `v8`, `latest` era **Ubuntu 26.04** con **Python 3.14**; dentro de unos meses podría ser otra versión y tu imagen cambiaría sin que tocaras nada. Con una versión fija, la imagen sale **siempre igual**.
- **Un `.dockerignore`** ([módulo 08](08-imagenes-y-dockerfile.md)) para que `COPY . .` no meta `.git`, `docs/`...

> 💡 **Alternativa más sencilla:** existen imágenes oficiales con Python ya instalado. Con ellas te ahorras el `RUN apt-get install`:
> ```dockerfile
> FROM python:3.12-slim
> WORKDIR /app
> COPY main.py .
> CMD ["python3", "main.py"]
> ```
> Es lo más habitual para proyectos de Python reales.

---

## ⚠️ Errores comunes

| Error | Causa | Solución |
|-------|-------|----------|
| `open Dockerfile: no such file or directory` | El Dockerfile no se llama `Dockerfile` | `docker build -f NOMBRE_DEL_ARCHIVO ...` |
| La imagen hace otra cosa (por ejemplo, arranca nginx) | Olvidaste el `-f` y se usó el `Dockerfile` normal | Repite el build con `-f Dockerfile.python` |
| `exec: "./entrypoint.sh": permission denied` | El script no tiene permiso de ejecución | `RUN chmod +x entrypoint.sh` |
| `exec ./entrypoint.sh: exec format error` | Forma exec y el script no tiene shebang | Añade `#!/bin/sh` en la primera línea |
| `exec ./entrypoint.sh: no such file or directory` (el archivo sí existe) | El script tiene saltos de línea de Windows (CRLF) | Guárdalo con finales de línea **LF** (en VS Code, abajo a la derecha) |
| El contenedor aparece como `Exited (0)` | El script terminó: es lo normal | Usa `--rm` y revisa la salida con `docker logs` |

---

## ✅ Resumen

```bash
# Construir eligiendo el Dockerfile con -f
docker build -f Dockerfile.python -t ubuntu-with-python:v8 .

# Ejecutar el script (y borrar el contenedor al terminar)
docker run --rm ubuntu-with-python:v8
```

- **Dockerizar** = empaquetar tu app en una imagen para ejecutarla con `docker run`.
- **`-f`** elige **qué Dockerfile** usar; el **`.`** sigue siendo el **contexto** (los archivos para `COPY`).
- Un **`entrypoint.sh`** permite hacer varias cosas al arrancar el contenedor.
- **`chmod +x`** es obligatorio para ejecutar el script con `./`.
- Forma exec `["./entrypoint.sh"]` = **shebang obligatorio** (`#!/bin/sh`), y los argumentos llegan en `$@`.
- Un contenedor de **script** termina al acabar (`Exited (0)`); uno de **servicio** sigue corriendo.
- Fija la versión de la imagen base (`ubuntu:24.04`, no `ubuntu`).
