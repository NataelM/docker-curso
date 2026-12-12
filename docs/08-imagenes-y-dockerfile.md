# 08 · Imágenes y Dockerfile

[⬅ Anterior: Redes](07-redes.md) · [Índice](../README.md) · [Siguiente: Dockerizar un script de Python ➡](09-dockerizar-script-python.md)

---

## 🎯 Objetivo

Dejar de usar solo imágenes de otros y **crear tu propia imagen** con un `Dockerfile`.

---

## 1. Repaso: ¿qué es una imagen?

Una **imagen** es una plantilla de solo lectura que contiene un sistema de archivos (sistema operativo, programas, librerías, tu código...) y las instrucciones para arrancar. Los **contenedores** se crean a partir de ella.

Hasta ahora hemos usado imágenes de Docker Hub (`ubuntu`, `nginx`, `mysql`). Pero ¿y si necesito un ubuntu que **ya traiga** Python, curl y un editor instalados? En lugar de instalarlos a mano en cada contenedor, **creo mi propia imagen**.

### Comandos para gestionar imágenes

| Comando | Qué hace |
|---------|----------|
| `docker images` (o `docker image ls`) | Lista las imágenes descargadas/creadas |
| `docker pull ubuntu:18.04` | Descarga una imagen sin crear contenedor |
| `docker image inspect IMAGEN` | Detalles de la imagen |
| `docker history IMAGEN` | Muestra las **capas** de la imagen y qué instrucción creó cada una |
| `docker tag IMAGEN:v4 IMAGEN:latest` | Pone **otra etiqueta** a una imagen que ya existe (no la copia) |
| `docker rmi IMAGEN` (o `docker image rm`) | Borra una imagen (no debe haber contenedores usándola) |
| `docker image prune` | Borra imágenes sin etiqueta (`<none>`) |

### Nombre y etiqueta (tag)

```
ubuntu : 18.04
──────   ─────
nombre   etiqueta (versión)
```

Si no pones etiqueta, Docker usa `latest`: `ubuntu` = `ubuntu:latest`.

> ⚠️ **`latest` NO significa "la más nueva".** Es solo el **nombre de etiqueta por defecto**. Si construyes `ubuntu-with-python` (→ `:latest`) y luego `ubuntu-with-python:v4`, `latest` **sigue siendo la primera**. Lo verás en la [sección 4](#versionar-tus-imágenes-con-etiquetas).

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

# variables de entorno
# las variables de entorno por convención van en mayúsculas
ENV DEBIAN_FRONTEND=noninteractive
ENV VERSION=1.0.0

# una especie de variable de entorno que se
# puede pasar al momento de construir la imagen
# son como variables en un lenguaje de programación,
# se pueden usar en cualquier parte del Dockerfile
ARG TEXT_EDITOR=nano

# directiva para ejecutar comandos dentro
# del contenedor (lista de instrucciones)
# la "\" es para dar un salto de linea
# las variables de entorno se mandan a llamar con "$"
RUN apt-get update && apt-get install -y \
    python3 \
    curl \
    nginx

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

# directiva para ejecutar un comando al momento de
# iniciar el contenedor
# CMD ["nginx", "-g", "daemon off;"]

# directiva para ejecutar un comando al momento de
# iniciar el contenedor
# la diferencia con CMD es que ENTRYPOINT
# no se puede sobreescribir
ENTRYPOINT ["nginx", "-g", "daemon off;"]
```

En resumen, esta receta dice:

1. **`FROM`**: parte de ubuntu 18.04.
2. **`ENV`**: define variables de entorno que **quedan dentro de la imagen**.
3. **`ARG`**: define una variable `TEXT_EDITOR` que puedo cambiar **al construir** (por defecto `nano`).
4. **`RUN`**: instala python3, curl y **nginx** (un servidor web).
5. **`COPY`**: mete en la imagen los archivos de mi proyecto (como `main.py`).
6. **`WORKDIR`**: usa `/app` como carpeta de trabajo.
7. **`ENTRYPOINT`**: al arrancar el contenedor, **ejecuta nginx**. La línea `CMD` está comentada: es la alternativa que probamos en la `v5`.

> 📜 **Historial de versiones de la imagen:**
>
> | Versión | Qué cambió |
> |---------|------------|
> | `latest` | La primera: `FROM` + `RUN` (python3, curl, nano) |
> | `v2`, `v3` | Versiones intermedias de prueba |
> | `v4` | `+ ENV` y `ARG`; construida con `--build-arg="TEXT_EDITOR=vim"` |
> | `v5` | El `RUN` instala `nginx` y se añade `CMD ["nginx", "-g", "daemon off;"]` |
> | `v6` | El `CMD` se comenta y se usa `ENTRYPOINT ["nginx", "-g", "daemon off;"]` |

### `FROM`: la imagen base

```dockerfile
FROM ubuntu:18.04
```

- **Siempre es la primera instrucción.** Indica sobre qué imagen construimos la nuestra.
- Formato `nombre:versión`. Sin versión → `latest`.
- Nuestra imagen será "ubuntu 18.04 + lo que añadamos después".

### `ENV`: variables de entorno dentro de la imagen

```dockerfile
ENV DEBIAN_FRONTEND=noninteractive
ENV VERSION=1.0.0
```

```dockerfile
ENV NOMBRE=valor
```

`ENV` crea una **variable de entorno** (como las del [módulo 05](05-variables-de-entorno.md)) que:

1. Está disponible **durante el build**, en los `RUN` que vienen después.
2. **Se queda guardada en la imagen**, así que todos los contenedores creados con ella la tienen.

```bash
docker run --rm ubuntu-with-python:v4 bash -c 'echo $VERSION'
# 1.0.0

docker image inspect --format '{{.Config.Env}}' ubuntu-with-python:v4
# [PATH=... DEBIAN_FRONTEND=noninteractive VERSION=1.0.0]
```

`ENV` define un **valor por defecto**: con `-e` lo puedes **sobrescribir** al crear el contenedor:

```bash
docker run --rm -e VERSION=2.0.0 ubuntu-with-python:v4 bash -c 'echo $VERSION'
# 2.0.0
```

> 💡 **¿Para qué sirve `DEBIAN_FRONTEND=noninteractive`?** Algunos paquetes de ubuntu (como `tzdata`, la zona horaria) **hacen preguntas** al instalarse ("¿En qué país estás?"). Durante el build nadie puede contestar y la construcción **se queda colgada**. Con esta variable, `apt-get` usa las respuestas por defecto sin preguntar. Es el mismo problema que resuelve `-y`, pero para las preguntas de configuración.
>
> Como `ENV` se queda en la imagen, esta variable sigue activa en tus contenedores. Muchos prefieren declararla con `ARG DEBIAN_FRONTEND=noninteractive`, que **solo existe durante el build**. Las dos formas sirven para aprender.

> 💡 Por convención, los nombres van en **MAYÚSCULAS**. Además, recuerda que **distinguen mayúsculas y minúsculas** (`$version` ≠ `$VERSION`).

### `ARG`: variables para el momento de construir

```dockerfile
ARG TEXT_EDITOR=nano
```

```dockerfile
ARG NOMBRE=valor_por_defecto
```

Un `ARG` es una variable que **solo existe mientras se construye la imagen**. Su gran ventaja: **puedes cambiar su valor desde la terminal** con `--build-arg`, sin tocar el Dockerfile:

```bash
docker build -t ubuntu-with-python:v4 --build-arg="TEXT_EDITOR=vim" .
```

| Construyes con... | `$TEXT_EDITOR` vale | Se instala |
|-------------------|---------------------|------------|
| `docker build -t img .` | `nano` (valor por defecto del `ARG`) | nano |
| `docker build -t img --build-arg="TEXT_EDITOR=vim" .` | `vim` | vim |

Así, **un mismo Dockerfile** genera imágenes distintas. Lo comprobé con la `v4`, cuando el `RUN` todavía instalaba `$TEXT_EDITOR`:

```bash
docker run --rm ubuntu-with-python:v4 which vim nano
# /usr/bin/vim        ← vim instalado; nano no aparece
```

> ℹ️ Desde la `v5`, el `RUN` instala `nginx` en lugar de `$TEXT_EDITOR`. El `ARG TEXT_EDITOR` sigue declarado pero **ya no se usa**: un `--build-arg="TEXT_EDITOR=vim"` ahora no cambiaría nada. Puedes borrar el `ARG` o volver a añadir `$TEXT_EDITOR` al `RUN`.

### Usar variables con `$`

Tanto las de `ENV` como las de `ARG` se usan escribiendo **`$NOMBRE`** (o `${NOMBRE}`) en las instrucciones que van **después** de declararlas:

```dockerfile
ARG TEXT_EDITOR=nano
RUN apt-get install -y $TEXT_EDITOR
#                      ─────────────
#   Docker lo sustituye por "nano" (o por lo que pases con --build-arg)
```

> ⚠️ **Una variable solo existe después de declararla.** El `$TEXT_EDITOR` de un `RUN` que esté **antes** del `ARG` estaría vacío. Así que no es "en cualquier parte del Dockerfile", sino **de ahí hacia abajo**.

### `ENV` vs `ARG` (la diferencia clave)

```
          docker build  (construir)          docker run  (contenedor)
        ┌────────────────────────────┐      ┌────────────────────────┐
 ARG    │ ✅ existe                   │      │ ❌ ya no existe         │
        └────────────────────────────┘      └────────────────────────┘
        ┌────────────────────────────┐      ┌────────────────────────┐
 ENV    │ ✅ existe                   │ ───► │ ✅ sigue existiendo     │
        └────────────────────────────┘      └────────────────────────┘
```

| | `ARG` | `ENV` |
|---|---|---|
| ¿Existe al construir (`RUN`)? | ✅ Sí | ✅ Sí |
| ¿Existe dentro del contenedor? | ❌ No | ✅ Sí |
| Cambiar su valor... | Al construir: `--build-arg NOMBRE=valor` | Al ejecutar: `docker run -e NOMBRE=valor` |
| Uso típico | Elegir qué instalar o qué versión usar **al construir** | Configurar la aplicación **mientras corre** |

Prueba de que el `ARG` desaparece en el contenedor:

```bash
docker run --rm ubuntu-with-python:v4 bash -c 'echo "editor=[$TEXT_EDITOR] version=[$VERSION]"'
# editor=[] version=[1.0.0]
#        ──         ─────
#   ARG: vacío      ENV: sigue ahí
```

> 🚨 **No pases contraseñas con `ARG`.** Aunque no exista en el contenedor, su valor **queda registrado** en el historial de la imagen y cualquiera puede verlo:
> ```bash
> docker history ubuntu-with-python:v4
> # RUN |1 TEXT_EDITOR=vim /bin/sh -c apt-get update ...   ← ¡se ve el valor!
> ```

### `RUN`: ejecutar comandos durante la construcción

```dockerfile
RUN apt-get update && apt-get install -y \
    python3 \
    curl \
    nginx
```

`RUN` ejecuta un comando **mientras se construye la imagen**, y el resultado (en este caso, los programas instalados) **queda guardado dentro de la imagen**.

Desglose del comando:

| Parte | Qué hace |
|-------|----------|
| `apt-get update` | Actualiza la lista de paquetes disponibles de ubuntu |
| `&&` | "Y luego, **si lo anterior salió bien**, ejecuta esto" |
| `apt-get install -y` | Instala paquetes. `-y` responde "sí" automáticamente (durante el build **nadie puede teclear "y"**; sin `-y` fallaría) |
| `python3 curl nginx` | Los paquetes a instalar. En la `v4` el último era `$TEXT_EDITOR`, que se sustituía por el valor del `ARG` |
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
docker run --rm ubuntu-with-python:v4 ls -a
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
docker run --rm ubuntu-with-python:v4 pwd
# /app                ← ya no empieza en "/", sino en /app

docker run --rm ubuntu-with-python:v4 python3 main.py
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

### `CMD`: el comando por defecto al arrancar el contenedor

```dockerfile
CMD ["nginx", "-g", "daemon off;"]
```

Hasta ahora todas las instrucciones trabajaban **al construir** la imagen. `CMD` es distinta: dice **qué se ejecuta cuando arranca un contenedor** creado con la imagen.

```
 RUN  → se ejecuta UNA vez, en docker build   → el resultado queda en la imagen
 CMD  → se ejecuta CADA vez, en docker run    → es el proceso principal del contenedor
```

> 💡 Recuerda el [módulo 03](03-interactuar-con-contenedores.md#3-contenedores-sin-servicios-por-qué-se-apaga-mi-contenedor): **un contenedor vive mientras su proceso principal esté vivo**. El proceso principal es justamente el `CMD` (o el `ENTRYPOINT`). Por eso la imagen `ubuntu` se apaga: su `CMD` es `["/bin/bash"]`, que termina enseguida si no tiene terminal.

#### ¿Por qué `-g "daemon off;"`?

Por defecto, nginx arranca en modo **daemon**: lanza el servidor en segundo plano y **el proceso que arrancaste termina**. Para Docker, eso significa que el proceso principal ha muerto, y **el contenedor se detiene** aunque nginx estuviera funcionando.

| Comando | Qué pasa |
|---------|----------|
| `nginx` | Se va a segundo plano, el proceso principal termina → ❌ el contenedor se apaga al instante |
| `nginx -g "daemon off;"` | nginx se queda en **primer plano** → ✅ el contenedor sigue vivo sirviendo la web |

`-g` le pasa a nginx una directiva de configuración: `daemon off;` (el `;` es parte de la sintaxis de nginx).

#### Probar el `CMD` (imagen `v5`)

```bash
docker run -d -p 8080:80 --name web-v5 ubuntu-with-python:v5
docker ps                               # COMMAND: "nginx -g 'daemon of…"  STATUS: Up
curl localhost:8080                     # <title>Welcome to nginx!</title>
```

¡Ya no hace falta `-dit` para mantenerlo vivo! nginx es un **servicio** que se queda corriendo.

#### ⭐ El `CMD` se **sobrescribe** con lo que escribes después de la imagen

Esto fue lo que pasó al ejecutar:

```bash
docker run -it ubuntu-with-python:v5 ls -al
```

```
total 44
drwxr-xr-x 4 root root 4096 ...  .
drwxrwxr-x 8 root root 4096 ...  .git
-rw-rw-r-- 1 root root  156 ...  .gitignore
...
```

**Lo que escribes después del nombre de la imagen reemplaza por completo el `CMD`:**

```
docker run -it ubuntu-with-python:v5   ls -al
                                       ──────
                       sustituye a  →  CMD ["nginx", "-g", "daemon off;"]
```

- Se ejecutó `ls -al` (en `/app`, gracias al `WORKDIR`) en lugar de nginx.
- nginx **nunca arrancó**.
- Cuando `ls` terminó, el contenedor se apagó (`Exited (0)`).

> 💡 **Esto ya lo habías usado sin saberlo.** En `docker run ubuntu-with-python python3 main.py`, el `python3 main.py` sustituía el `CMD` de la imagen (el `/bin/bash` heredado de ubuntu). Ojo: `docker exec` es otra cosa: lanza un proceso **extra** en un contenedor que ya está corriendo y no toca el `CMD`. Por eso `CMD` es ideal como **valor por defecto que se puede cambiar**.

> 💡 Si un Dockerfile tiene **varios** `CMD`, solo cuenta **el último**.

### `ENTRYPOINT`: el comando fijo al arrancar el contenedor

```dockerfile
ENTRYPOINT ["nginx", "-g", "daemon off;"]
```

También define **qué se ejecuta al arrancar el contenedor**, igual que `CMD`. La diferencia está en lo que pasa con lo que escribes después de la imagen: **no reemplaza** el `ENTRYPOINT`, sino que **se le añade al final como argumentos**.

Con la imagen `v6` (la que usa `ENTRYPOINT`):

```bash
docker run --rm ubuntu-with-python:v6 ls -al
# nginx: invalid option: "ls"
```

¿Por qué? Docker ejecutó en realidad esto:

```
nginx -g "daemon off;" ls -al
└──── ENTRYPOINT ────┘ └─┬──┘
                         └── lo que escribiste, AÑADIDO al final
```

nginx no entiende la opción `ls`, da error y el contenedor se detiene (`Exited (1)`).

En cambio, si le pasas **opciones que nginx sí entiende**, funcionan. Por ejemplo, `-T` comprueba la configuración de nginx:

```bash
docker run --rm ubuntu-with-python:v6 -T
# → se ejecuta: nginx -g "daemon off;" -T
# nginx: configuration file /etc/nginx/nginx.conf test is successful
```

> 💡 Así, la imagen se comporta **como si fuera el propio programa**: `docker run mi-imagen OPCIONES` ≈ `nginx OPCIONES`.

#### ⚠️ "No se puede sobrescribir"... casi

El comentario del Dockerfile dice que `ENTRYPOINT` no se puede sobrescribir. Es verdad **con los argumentos normales**, pero sí se puede reemplazar a propósito con el flag **`--entrypoint`**:

```bash
docker run --rm --entrypoint ls ubuntu-with-python:v6 -al
#               ──────────────                          ───
#               nuevo programa                          sus argumentos (van DESPUÉS de la imagen)
```

```bash
# Entrar con bash a una imagen que tiene ENTRYPOINT
docker run -it --entrypoint bash ubuntu-with-python:v6
```

> 💡 La forma más simple de "mirar dentro" de un contenedor con `ENTRYPOINT` que **ya está corriendo** es `docker exec`, que no se ve afectado ni por `CMD` ni por `ENTRYPOINT`:
> ```bash
> docker run -d -p 8080:80 --name web-v6 ubuntu-with-python:v6
> docker exec -it web-v6 bash
> ```

### `CMD` vs `ENTRYPOINT` (comparación)

Con el mismo comando, `docker run IMAGEN ls -al`:

```
            CMD ["nginx","-g","daemon off;"]        ENTRYPOINT ["nginx","-g","daemon off;"]
            (v5)                                     (v6)
            ───────────────────────────────         ────────────────────────────────────────
Se ejecuta:  ls -al                                  nginx -g "daemon off;" ls -al
             (el CMD se REEMPLAZA)                   (los argumentos se AÑADEN)
Resultado:   lista los archivos y termina            nginx: invalid option: "ls"
```

| | `CMD` | `ENTRYPOINT` |
|---|---|---|
| ¿Cuándo se ejecuta? | Al arrancar el contenedor (`docker run`) | Al arrancar el contenedor (`docker run`) |
| `docker run IMAGEN algo` | `algo` **reemplaza** el `CMD` | `algo` se **añade** como argumentos al `ENTRYPOINT` |
| ¿Cómo lo cambio? | Escribiendo otro comando después de la imagen | Con `--entrypoint PROGRAMA` |
| Idea | "Haz esto **por defecto**, salvo que te diga otra cosa" | "Esta imagen **es** este programa" |
| Uso típico | Imágenes de uso general (`ubuntu` → `bash`) | Imágenes que son una herramienta o un servicio fijo |
| ¿Varios en el Dockerfile? | Solo vale el último | Solo vale el último |

> 💡 **Cómo elegir:**
> - ¿Quieres que el usuario pueda ejecutar fácilmente **otro comando**? → `CMD`.
> - ¿La imagen debe ejecutar **siempre el mismo programa** y solo cambian sus opciones? → `ENTRYPOINT`.

#### Combinarlos: `ENTRYPOINT` + `CMD`

Cuando están los dos, **`ENTRYPOINT` es el programa** y **`CMD` son sus argumentos por defecto**, que puedes cambiar:

```dockerfile
ENTRYPOINT ["echo", "Hola"]
CMD ["mundo"]
```

```bash
docker run --rm mi-imagen           # Hola mundo    (ENTRYPOINT + CMD)
docker run --rm mi-imagen Docker    # Hola Docker   ("Docker" reemplaza al CMD)
```

Aplicado a nuestro nginx, la versión más flexible sería:

```dockerfile
ENTRYPOINT ["nginx"]
CMD ["-g", "daemon off;"]
```

- `docker run imagen` → `nginx -g "daemon off;"` (arranca el servidor)
- `docker run imagen -T` → `nginx -T` (comprueba la configuración)

### Forma *exec* `["..."]` vs forma *shell*

`CMD` y `ENTRYPOINT` se pueden escribir de dos maneras:

```dockerfile
# Forma EXEC (recomendada): una lista JSON
CMD ["nginx", "-g", "daemon off;"]

# Forma SHELL: texto normal
CMD nginx -g "daemon off;"
```

| | Forma exec `["a", "b"]` | Forma shell `a b` |
|---|---|---|
| Cómo se ejecuta | Directamente el programa | A través de `/bin/sh -c "..."` |
| Variables `$NOMBRE` | ❌ **No** se sustituyen (`"$NOMBRE"` sale tal cual) | ✅ Se sustituyen |
| Con `ENTRYPOINT` | Recibe los argumentos de `docker run` | ❌ **Ignora** los argumentos de `docker run` |
| ¿Cuál usar? | ✅ Casi siempre | Solo si necesitas cosas del shell (`$VAR`, `&&`, `|`) |

Lo comprobé con dos imágenes de prueba:

| Dockerfile (con `ENV NOMBRE=curso`) | Salida de `docker run` |
|-------------------------------------|------------------------|
| `CMD echo "shell: $NOMBRE"` | `shell: curso` |
| `CMD ["echo", "exec: $NOMBRE"]` | `exec: $NOMBRE` ← ¡sin sustituir! |

> ⚠️ En la forma exec hay que usar **comillas dobles** `"`. Con comillas simples `'` Docker no la reconoce como lista JSON y la trata como forma shell.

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

### Construir con versión y `--build-arg`

Este es el comando completo que usamos en el curso:

```bash
docker build -t ubuntu-with-python:v4 --build-arg="TEXT_EDITOR=vim" .
```

| Parte | Qué significa |
|-------|---------------|
| `docker build` | Construir una imagen |
| `-t ubuntu-with-python:v4` | Nombre **`ubuntu-with-python`** con la etiqueta (versión) **`v4`** |
| `--build-arg="TEXT_EDITOR=vim"` | Da el valor `vim` al `ARG TEXT_EDITOR` del Dockerfile, en lugar de su valor por defecto (`nano`) |
| `.` | Contexto: la carpeta actual |

Detalles de `--build-arg`:

- Las comillas son opcionales: `--build-arg TEXT_EDITOR=vim` funciona igual.
- Puedes repetirlo para varios `ARG`: `--build-arg A=1 --build-arg B=2`.
- El nombre tiene que coincidir **exactamente** con un `ARG` del Dockerfile. Si no existe, Docker muestra un aviso (*"One or more build-args ... were not consumed"*) y lo ignora.
- **No** sirve para cambiar un `ENV`: eso se hace con `-e` en `docker run`.

### Versionar tus imágenes con etiquetas

Cada vez que construyes con una etiqueta distinta, guardas **otra versión** de la imagen. Las anteriores no se borran:

```bash
docker build -t ubuntu-with-python .                                     # → :latest
docker build -t ubuntu-with-python:v2 .
docker build -t ubuntu-with-python:v3 .
docker build -t ubuntu-with-python:v4 --build-arg="TEXT_EDITOR=vim" .
```

```bash
docker images ubuntu-with-python
```

```
IMAGE                       ID             DISK USAGE
ubuntu-with-python:latest   70cf1ef9ae42        207MB   ← ¡la PRIMERA que construí!
ubuntu-with-python:v2       ef18f25a4952        208MB
ubuntu-with-python:v3       403e08b83592        208MB
ubuntu-with-python:v4       94def44d15c8        260MB   ← con vim (pesa más que nano)
```

Para usar una versión concreta, escribe su etiqueta:

```bash
docker run -it ubuntu-with-python:v4 bash   # usa la v4
docker run -it ubuntu-with-python bash      # usa :latest → ¡la primera, no la v4!
```

> ⚠️ **Trampa típica:** `latest` **no se actualiza sola**. Solo cambia cuando construyes **sin etiqueta** (o con `:latest`). Si quieres que `latest` apunte a tu última versión, ponle **las dos etiquetas** al construir:
> ```bash
> docker build -t ubuntu-with-python:v4 -t ubuntu-with-python:latest --build-arg="TEXT_EDITOR=vim" .
> ```
> O añádele la etiqueta a una imagen que ya existe con `docker tag`:
> ```bash
> docker tag ubuntu-with-python:v4 ubuntu-with-python:latest
> ```

> 💡 Borrar una versión vieja: `docker rmi ubuntu-with-python:v2`.

### ¿Qué verás?

Docker ejecuta las instrucciones una a una y muestra el progreso:

```
[+] Building 45.2s (9/9) FINISHED
 => [internal] load build definition from Dockerfile
 => [internal] load .dockerignore
 => [1/4] FROM docker.io/library/ubuntu:18.04
 => [internal] load build context              ← envía los archivos de "." a Docker
 => [2/4] RUN apt-get update && apt-get install -y python3 curl vim
 => [3/4] COPY . /app
 => [4/4] WORKDIR /app
 => exporting to image
 => => naming to docker.io/library/ubuntu-with-python:v4
```

> 💡 `ENV` y `ARG` no aparecen como pasos numerados porque no crean archivos: solo guardan configuración.

### Comprobar que la imagen existe

```bash
docker images
```

```
REPOSITORY           TAG       IMAGE ID       CREATED          SIZE
ubuntu-with-python   v4        94def44d15c8   10 seconds ago   ...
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
│ ENV ... / ARG ...                    │  ← solo configuración (0 B)
├──────────────────────────────────────┤
│ Capa 1: FROM ubuntu:18.04            │  ← imagen base
└──────────────────────────────────────┘
```

- Si vuelves a ejecutar `docker build` **sin cambiar nada**, Docker reutiliza las capas guardadas (`CACHED`) y termina en segundos.
- Si una capa cambia, Docker **la rehace junto con todas las que tiene encima**, pero reutiliza las de debajo.
- `COPY` es especial: Docker revisa **el contenido de los archivos**. Si cambias **cualquier archivo** del contexto (aunque sea `main.py`), la capa de `COPY` y las de encima se rehacen.
- Si cambias el valor de un `--build-arg`, se rehacen las capas que lo usan. Por ejemplo, con `TEXT_EDITOR=vim` en lugar de `nano`, el `RUN` vuelve a ejecutarse.
- Ver las capas y lo que pesa cada una: `docker history ubuntu-with-python:v4`

> 💡 **¿Por qué el orden importa?** Ponemos lo que **cambia poco** (`RUN apt-get install`) **antes** de lo que **cambia mucho** (`COPY` del código). Así, al editar `main.py` solo se rehace `COPY`, que tarda un segundo, y no vuelve a instalarse todo. Si el `COPY` estuviera antes del `RUN`, **cada cambio de código reinstalaría python3, curl y nano**.

> 💡 Forzar una construcción desde cero: `docker build --no-cache -t ubuntu-with-python .`

---

## 6. Usar mi imagen

Se usa **igual que cualquier imagen** de Docker Hub. La forma de usarla depende de si tiene `CMD` o `ENTRYPOINT`.

### Imagen sin `CMD` ni `ENTRYPOINT` propios (hasta la `v4`)

Hereda el `CMD ["/bin/bash"]` de ubuntu, así que lo que escribas después de la imagen se ejecuta directamente:

```bash
# Crear un contenedor con mi imagen y entrar en él
docker run -it --name mi-python ubuntu-with-python:v4 bash

# Gracias a WORKDIR, ya estás DENTRO de /app:
root@...:/app# ls              ← main.py y el resto de archivos copiados
root@...:/app# python3 main.py
hola mundo
root@...:/app# python3 --version
root@...:/app# echo $VERSION   ← variable de ENV
1.0.0
root@...:/app# exit
```

> 💡 Si construiste con `--build-arg="TEXT_EDITOR=vim"`, dentro tendrás `vim` en lugar de `nano`.

O sin entrar, con un contenedor de "usar y tirar":

```bash
docker run --rm ubuntu-with-python:v4 python3 main.py
# hola mundo
```

Y también le puedes aplicar todo lo aprendido: `-dit`, `-v`, `--network`, `-e`...

```bash
docker run -dit --name python-curso ubuntu-with-python:v4
docker exec python-curso python3 main.py     # exec también empieza en /app
# hola mundo
```

### Imagen con `ENTRYPOINT` de nginx (`v6`)

Ahora la imagen **es un servidor web**. Se usa como el nginx del [módulo 02](02-comandos-basicos.md):

```bash
docker run -d -p 8080:80 --name web-v6 ubuntu-with-python:v6
curl localhost:8080                          # o abre http://localhost:8080 en el navegador
docker exec -it web-v6 bash                  # entrar (exec no se ve afectado por ENTRYPOINT)
docker exec web-v6 python3 main.py           # python sigue instalado
```

Para ejecutar otro programa en lugar de nginx, usa `--entrypoint`:

```bash
docker run --rm --entrypoint python3 ubuntu-with-python:v6 main.py
# hola mundo
```

> 💡 **Recuerda:** si editas `main.py`, **reconstruye** la imagen (`docker build -t ubuntu-with-python .`) y crea un contenedor nuevo para ver el cambio.
>
> Mientras desarrollas, puedes "tapar" la carpeta copiada con un bind mount de tu PC. Así ves los cambios sin reconstruir:
> ```bash
> docker run --rm -v "$(pwd)":/app ubuntu-with-python:v4 python3 main.py
> ```
> El volumen montado en `/app` **oculta** lo que `COPY` metió en esa carpeta y muestra tus archivos actuales.

---

## 7. Flujo completo (para recordar)

```bash
# 1. Escribir el Dockerfile
# 2. Construir la imagen con una etiqueta nueva (desde la carpeta del Dockerfile)
docker build -t ubuntu-with-python:v6 .
# 3. Comprobar que existe
docker images ubuntu-with-python
# 4. Crear un contenedor con ella (¡escribe la etiqueta!)
docker run -d -p 8080:80 --name web-v6 ubuntu-with-python:v6     # arranca su ENTRYPOINT (nginx)
docker exec -it web-v6 bash                                       # entrar a mirar
# 5. Si cambias el Dockerfile O tus archivos (main.py...), vuelve al paso 2 (con v7, v8...)
```

---

## 📌 Instrucciones del Dockerfile vistas hasta ahora

| Instrucción | Para qué sirve |
|-------------|----------------|
| `FROM imagen:versión` | Imagen base. Siempre la primera |
| `ENV NOMBRE=valor` | Variable de entorno: existe al construir **y** en el contenedor (se cambia con `docker run -e`) |
| `ARG NOMBRE=valor` | Variable **solo para el build** (se cambia con `docker build --build-arg`) |
| `RUN comando` | Ejecuta un comando **al construir** la imagen; el resultado queda guardado en ella |
| `COPY origen destino` | Copia archivos de tu PC (del contexto) a la imagen |
| `WORKDIR /ruta` | Carpeta de trabajo para las instrucciones siguientes y donde arranca el contenedor |
| `CMD ["prog", "arg"]` | Comando **por defecto** al arrancar el contenedor. Lo de después de la imagen en `docker run` **lo reemplaza** |
| `ENTRYPOINT ["prog", "arg"]` | Programa **fijo** al arrancar. Lo de después de la imagen **se añade como argumentos**; se cambia con `--entrypoint` |
| `# texto` | Comentario |

Archivo relacionado: **`.dockerignore`**, la lista de archivos que `COPY` debe ignorar.

> 🚧 *Este módulo se ampliará a medida que avance el curso (nuevas instrucciones del Dockerfile).*

---

## ✅ Resumen

- `Dockerfile` = receta. `docker build` = construir la imagen. `docker run` = crear contenedores con ella.
- `FROM` elige la base; `RUN` instala o configura cosas dentro de la imagen.
- `ENV` = variable que **se queda** en la imagen y en los contenedores. `ARG` = variable **solo del build**, que cambias con `--build-arg`. Las dos se usan con `$NOMBRE`.
- No pongas contraseñas en `ARG`: se ven en `docker history`.
- Etiqueta tus versiones (`-t imagen:v4`). `latest` **no** es "la más nueva", solo la etiqueta por defecto.
- `RUN` se ejecuta al **construir**; `CMD` y `ENTRYPOINT`, al **arrancar** el contenedor (son su proceso principal).
- `docker run IMAGEN ls -al`: con `CMD` → se ejecuta `ls -al` (**reemplaza**); con `ENTRYPOINT` → `nginx ... ls -al` (**se añade**). `ENTRYPOINT` se cambia con `--entrypoint`.
- `ENTRYPOINT` + `CMD` juntos: programa fijo + argumentos por defecto.
- Usa la forma exec `["prog", "arg"]`, con comillas dobles. Un servicio debe quedarse en **primer plano** (`daemon off;`) o el contenedor se apaga.
- `COPY . /app` mete tus archivos en la imagen; es una **foto en el momento del build**, así que si los cambias hay que reconstruir.
- `WORKDIR /app` es un `cd` permanente: el contenedor arranca ahí.
- `.dockerignore` evita copiar lo que no hace falta (`.git`, `.env`...).
- `docker build -t nombre .` → **`-t`** pone el nombre, **`.`** es la carpeta de contexto.
- Cada instrucción es una capa con caché: pon lo que **cambia poco** (`RUN install`) **antes** de lo que **cambia mucho** (`COPY`).
