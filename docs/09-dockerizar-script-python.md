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

**En una frase:** *"durante el build, haz que `entrypoint.sh` se pueda ejecutar como un programa"*.

#### Palabra por palabra

| Parte | Significado |
|-------|-------------|
| `RUN` | Instrucción del Dockerfile: ejecuta un comando **durante el `docker build`** y guarda el resultado en la imagen. No se ejecuta al arrancar el contenedor |
| `chmod` | Comando de Linux. Viene de *change mode* y sirve para **cambiar los permisos** de un archivo |
| `+` | **Añadir** un permiso. Con `-` se quitaría: `chmod -x` |
| `x` | El permiso de **ejecución** (*execute*) |
| `entrypoint.sh` | El archivo al que se lo damos. Como antes pusimos `WORKDIR /app`, es `/app/entrypoint.sh` |

#### ¿Qué son los permisos en Linux?

En Linux cada archivo tiene **3 permisos posibles**:

| Letra | Permiso | Permite... |
|-------|---------|------------|
| `r` | *read*, leer | ver el contenido (`cat archivo`) |
| `w` | *write*, escribir | modificarlo |
| `x` | *execute*, ejecutar | ejecutarlo como programa (`./archivo`) |

Los ves con `ls -l`. Así está tu `entrypoint.sh` en el PC:

```bash
ls -l entrypoint.sh
# -rw-rw-r-- 1 jonat jonat ... entrypoint.sh
```

Cómo leer `-rw-rw-r--`:

```
-   rw-   rw-   r--
│    │     │     └── otros usuarios: solo leer
│    │     └──────── grupo:          leer y escribir
│    └────────────── dueño (jonat):  leer y escribir
└─────────────────── tipo: "-" = archivo normal ("d" = carpeta)
```

Un guion `-` significa "este permiso **no** lo tiene". Aquí **no hay ninguna `x`**, así que el archivo **no es ejecutable**: es solo texto.

#### ¿Por qué hace falta en el Dockerfile?

`COPY` mete el archivo en la imagen **con los mismos permisos** que tiene en tu PC, así que dentro de la imagen tampoco es ejecutable. `chmod +x` le añade la `x` (al dueño, al grupo y a otros). Lo comprobé poniendo un `ls -l` antes y después del `chmod` en un build de prueba:

```
-rw-rw-r-- 1 root root ... entrypoint.sh    ← antes del chmod
-rwxrwxr-x 1 root root ... entrypoint.sh    ← después: cada grupo ganó su "x"
```

Y en tu imagen `v8` también se ve:

```bash
docker run --rm --entrypoint ls ubuntu-with-python:v8 -l entrypoint.sh
# -rwxrwxr-x ... entrypoint.sh
```

Sin ese `chmod`, el contenedor **no arranca** (lo comprobé con una imagen de prueba):

```
/bin/sh: 1: ./entrypoint.sh: Permission denied
```

> ⚠️ **Ojo con el orden:** el `chmod` tiene que ir **después** del `COPY`, porque antes el archivo todavía no existe en la imagen. Si lo pones antes, el build falla:
> ```
> chmod: cannot access 'entrypoint.sh': No such file or directory
> ```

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

## 5. ¿Por qué ignora lo que escribo después de la imagen?

Tu `ENTRYPOINT` está en **forma shell** (sin corchetes), que vimos en el [módulo 08](08-imagenes-y-dockerfile.md#forma-exec--vs-forma-shell):

```dockerfile
ENTRYPOINT ./entrypoint.sh
```

Docker lo ejecuta como `/bin/sh -c ./entrypoint.sh`, y en esa forma **los argumentos de `docker run` se ignoran**:

```bash
docker run --rm ubuntu-with-python:v8 ls -al
# hola mundo           ← el "ls -al" se ignoró por completo
```

---

## ⚠️ Errores comunes

| Error | Causa | Solución |
|-------|-------|----------|
| `open Dockerfile: no such file or directory` | El Dockerfile no se llama `Dockerfile` | `docker build -f NOMBRE_DEL_ARCHIVO ...` |
| La imagen hace otra cosa (por ejemplo, arranca nginx) | Olvidaste el `-f` y se usó el `Dockerfile` normal | Repite el build con `-f Dockerfile.python` |
| `/bin/sh: 1: ./entrypoint.sh: Permission denied` | El script no tiene permiso de ejecución | `RUN chmod +x entrypoint.sh`, **después** del `COPY` |
| `chmod: cannot access 'entrypoint.sh'` | El `chmod` está antes del `COPY` | Mueve el `chmod` debajo del `COPY` |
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
- Con `ENTRYPOINT` en forma shell, lo que escribes después de la imagen en `docker run` se ignora.
- Un contenedor de **script** termina al acabar (`Exited (0)`); uno de **servicio** sigue corriendo.
