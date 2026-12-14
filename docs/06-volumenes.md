# 06 · Volúmenes

[⬅ Anterior: Variables de entorno](05-variables-de-entorno.md) · [Índice](../README.md) · [Siguiente: Redes ➡](07-redes.md)

---

## 🎯 Objetivo

Guardar datos **fuera** del contenedor para que no se pierdan, y **compartir archivos** entre contenedores o con tu PC.

---

## 1. ¿Qué es un volumen y por qué lo necesito?

Los archivos que crea un contenedor viven **dentro** del contenedor. Si lo borras (`docker rm`), **se pierden para siempre**. 😱

Imagina una base de datos MySQL: si borras el contenedor, adiós a todas tus tablas.

Un **volumen** es una carpeta que vive **fuera del contenedor** (la gestiona Docker o está en tu PC) y que se "conecta" (monta) en una ruta dentro del contenedor.

```
      Tu computadora                         Contenedor
┌───────────────────────┐              ┌───────────────────────┐
│                       │   montado    │                       │
│  Volumen docker-curso ├─────────────►│  /docker-curso        │
│  (los datos viven     │              │  (el contenedor ve    │
│   AQUÍ)               │              │   una carpeta normal) │
└───────────────────────┘              └───────────────────────┘
       Sobrevive aunque                     Si se borra, los
       borres el contenedor                 datos siguen a salvo
```

> 💡 **Analogía:** el contenedor es una computadora prestada; el volumen es tu **USB**. Puedes devolver la computadora y quedarte con el USB, o conectarlo a otra.

---

## 2. Sintaxis: el flag `-v`

```bash
-v ORIGEN:DESTINO
```

```
         -v   docker-curso   :   /docker-curso
              ────────────       ─────────────
               IZQUIERDA           DERECHA
          ¿DE DÓNDE salen      ¿DÓNDE aparecen
           los datos?           dentro del contenedor?
```

| Lado | Qué es | Ejemplos |
|------|--------|----------|
| **Izquierdo (origen)** | **Fuera** del contenedor. Puede ser: <br>• el **nombre de un volumen** de Docker → `docker-curso` <br>• una **ruta de tu PC** (empieza por `/` o `./`) → `/home/yo/datos` | `docker-curso` |
| **Derecho (destino)** | Ruta **dentro** del contenedor donde se verá la carpeta. Siempre es una ruta absoluta (empieza por `/`). Si no existe, Docker la crea. | `/docker-curso`, `/var/lib/mysql` |

> 💡 Es el mismo patrón que `-p`: **afuera : adentro**.

> 💡 Docker distingue el tipo por el lado izquierdo:
> - `docker-curso` (un nombre) → **volumen administrado por Docker**
> - `/ruta/...`, `./ruta` o `$(pwd)/...` (una ruta) → **bind mount** (volumen "manual")

---

## 3. Volúmenes administrados por Docker

Docker los crea y los guarda en su propia carpeta interna (en Linux: `/var/lib/docker/volumes/`). Tú solo te preocupas del **nombre**. Es la opción **recomendada** para datos de aplicaciones (bases de datos, etc.).

### Comandos `docker volume`

> ⚠️ **Ojo:** el comando es `docker volume` (en inglés), no `docker volumen`.

| Comando | Qué hace | Ejemplo |
|---------|----------|---------|
| `docker volume create NOMBRE` | **Crea** un volumen vacío | `docker volume create docker-curso` |
| `docker volume ls` | **Lista** todos los volúmenes | `docker volume ls` |
| `docker volume inspect NOMBRE` | Muestra **detalles**: dónde está guardado (`Mountpoint`), driver, fecha | `docker volume inspect docker-curso` |
| `docker volume rm NOMBRE` | **Borra** un volumen (y sus datos). No se puede si un contenedor lo está usando | `docker volume rm docker-curso` |
| `docker volume prune -a` | **Borra todos** los volúmenes que no usa ningún contenedor (sin `-a`, solo los que no tienen nombre). 🚨 Cuidado | `docker volume prune -a` |

### `docker volume create -d` (driver)

```bash
docker volume create -d local docker-curso
```

`-d` es la forma corta de `--driver`. El **driver** indica **dónde y cómo** se guardan los datos del volumen:

| Driver | Dónde guarda los datos |
|--------|------------------------|
| `local` (por defecto) | En el disco de tu propia máquina |
| Drivers de plugins (NFS, cloud, etc.) | En otro servidor, en la nube... |

Como `local` es el valor por defecto, estos dos comandos son equivalentes:

```bash
docker volume create docker-curso
docker volume create -d local docker-curso
```

> ⚠️ No confundas: en `docker run`, `-d` significa *detached*; en `docker volume create`, `-d` significa *driver*. Cada comando tiene sus propios flags.

> 💡 Si usas `-v nombre:/ruta` con un volumen que **no existe**, `docker run` lo crea automáticamente.

---

## 4. Ejemplo: MySQL con el volumen `docker-curso`

MySQL guarda sus datos en `/var/lib/mysql` **dentro** del contenedor. Si montamos un volumen ahí, los datos sobreviven aunque borremos el contenedor.

```bash
# 1. Crear el volumen
docker volume create docker-curso

# 2. Arrancar MySQL usando el volumen
docker run -d \
  -p 3309:3306 \
  --name mysql-volumen \
  -e MYSQL_ROOT_PASSWORD=contraseña \
  -e MYSQL_DATABASE=test \
  -v docker-curso:/var/lib/mysql \
  mysql
```

`-v docker-curso:/var/lib/mysql` → los datos que MySQL escribe en `/var/lib/mysql` en realidad se guardan en el volumen `docker-curso`.

### Prueba de que los datos persisten

```bash
# Crear una tabla
docker exec -it mysql-volumen mysql -u root -p test
# mysql> CREATE TABLE alumnos (nombre VARCHAR(50));
# mysql> INSERT INTO alumnos VALUES ('Ana');
# mysql> exit

# Borrar el contenedor por completo
docker rm -f mysql-volumen

# Crear uno NUEVO con el MISMO volumen
docker run -d -p 3309:3306 --name mysql-volumen-2 \
  -e MYSQL_ROOT_PASSWORD=contraseña \
  -v docker-curso:/var/lib/mysql \
  mysql

# Comprobar (espera unos segundos a que arranque)
docker exec -it mysql-volumen-2 mysql -u root -p test
# mysql> SELECT * FROM alumnos;    ← ¡'Ana' sigue ahí! 🎉
```

---

## 5. Compartir archivos entre contenedores (paso a paso)

Un mismo volumen se puede montar en **varios contenedores a la vez**. Lo que uno escribe, el otro lo ve **al instante**, porque en realidad están mirando **la misma carpeta**.

```
┌──────────────────┐                              ┌──────────────────┐
│ ubuntu-volumen   │                              │ ubuntu-volumen-2 │
│                  │      ┌────────────────┐      │                  │
│  /docker-curso ──┼─────►│ Volumen        │◄─────┼── /docker-curso  │
│                  │      │ docker-curso   │      │                  │
└──────────────────┘      │  saludo.txt    │      └──────────────────┘
                          └────────────────┘
```

### Paso 1: crear el volumen

```bash
docker volume create docker-curso
```

### Paso 2: primer contenedor con el volumen

```bash
docker run -dit -v docker-curso:/docker-curso --name ubuntu-volumen ubuntu
```

Desglose:

| Parte | Significado |
|-------|-------------|
| `-dit` | En segundo plano + interactivo + terminal → mantiene vivo el contenedor de ubuntu (ver [módulo 03](03-interactuar-con-contenedores.md#3-contenedores-sin-servicios-por-qué-se-apaga-mi-contenedor)) |
| `-v docker-curso:/docker-curso` | **Izquierda** `docker-curso` = el volumen que creamos. **Derecha** `/docker-curso` = la carpeta donde aparecerá dentro del contenedor |
| `--name ubuntu-volumen` | Nombre del contenedor |
| `ubuntu` | Imagen |

> 💡 Aquí el volumen y la carpeta se llaman igual por comodidad, pero **no tienen por qué**. Esto también es válido: `-v docker-curso:/datos`

> ⚠️ Fíjate en que **hace falta el `-v`** antes de `docker-curso:/docker-curso`. Sin él, Docker pensaría que `docker-curso:/docker-curso` es el nombre de la imagen y daría error.

### Paso 3: escribir un archivo desde el primer contenedor

```bash
docker exec -it ubuntu-volumen bash
root@...:/# cd /docker-curso
root@...:/docker-curso# echo "Hola desde el contenedor 1" > saludo.txt
root@...:/docker-curso# ls
saludo.txt
root@...:/docker-curso# exit
```

### Paso 4: segundo contenedor con el MISMO volumen

```bash
docker run -dit -v docker-curso:/docker-curso --name ubuntu-volumen-2 ubuntu
```

### Paso 5: leer el archivo desde el segundo contenedor

```bash
docker exec ubuntu-volumen-2 cat /docker-curso/saludo.txt
# Hola desde el contenedor 1     ← ¡lo escribió el OTRO contenedor! 🎉
```

### Paso 6: comunicación en sentido contrario

```bash
docker exec ubuntu-volumen-2 bash -c "echo 'Respuesta del contenedor 2' >> /docker-curso/saludo.txt"
docker exec ubuntu-volumen cat /docker-curso/saludo.txt
# Hola desde el contenedor 1
# Respuesta del contenedor 2
```

### Paso 7: los datos sobreviven a los contenedores

```bash
docker rm -f ubuntu-volumen ubuntu-volumen-2   # borramos AMBOS contenedores
docker volume ls                               # el volumen docker-curso sigue ahí
docker run --rm -v docker-curso:/docker-curso ubuntu cat /docker-curso/saludo.txt
# Hola desde el contenedor 1
# Respuesta del contenedor 2
```

> 💡 `--rm` borra el contenedor automáticamente en cuanto termina. Es ideal para comandos de "usar y tirar".

---

## 6. Volumen manual (bind mount)

En lugar de dejar que Docker decida dónde guardar los datos, **tú eliges una carpeta de tu PC**. Se nota porque el lado izquierdo es una **ruta**:

```bash
-v /ruta/absoluta/en/mi/pc:/ruta/en/el/contenedor
```

### Ejemplo: compartir la carpeta actual con un contenedor

```bash
mkdir -p compartida
echo "Archivo creado en mi PC" > compartida/desde-pc.txt

docker run -dit -v "$(pwd)/compartida":/compartida --name ubuntu-manual ubuntu

# El contenedor ve el archivo que creaste en tu PC
docker exec ubuntu-manual cat /compartida/desde-pc.txt

# Y lo que crea el contenedor aparece en tu PC
docker exec ubuntu-manual touch /compartida/desde-contenedor.txt
ls compartida/      # desde-contenedor.txt  desde-pc.txt
```

> 💡 `$(pwd)` se sustituye por la ruta de la carpeta donde estás. También vale `./compartida`. Lo importante es que la ruta empiece por `/` o `./`: si escribes solo `compartida:/compartida`, Docker lo interpreta como el **nombre de un volumen**, no como una carpeta.

### ¿Cuál uso?

| | Volumen de Docker (`nombre:/ruta`) | Bind mount (`/ruta/pc:/ruta`) |
|---|---|---|
| ¿Dónde están los datos? | Donde Docker decida (`docker volume inspect` te lo dice) | En la carpeta de tu PC que tú elegiste |
| Se gestiona con `docker volume` | ✅ Sí | ❌ No (es una carpeta normal) |
| Editar archivos desde tu PC | Incómodo | ✅ Muy fácil |
| Uso típico | **Datos de apps**: bases de datos | **Desarrollo**: editar código en tu PC y que el contenedor lo vea al instante; archivos de configuración |

---

## ✅ Resumen

```bash
docker volume create docker-curso                # crear
docker volume ls                                 # listar
docker volume inspect docker-curso               # detalles
docker volume rm docker-curso                    # borrar
docker volume prune -a                           # borrar los que no se usan

docker run -v docker-curso:/docker-curso ...     # volumen de Docker
docker run -v "$(pwd)/carpeta":/carpeta ...      # bind mount (carpeta de mi PC)
```

- **Izquierda** = fuera (volumen o carpeta de tu PC). **Derecha** = dentro del contenedor.
- Varios contenedores pueden compartir el mismo volumen.
- Borrar el contenedor **no** borra el volumen.
