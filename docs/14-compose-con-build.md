# 14 · Docker Compose con `build`: tu propia imagen desde un Dockerfile

[⬅ Anterior: Un stack con Docker Compose](13-stack-python-mysql-phpmyadmin.md) · [Índice](../README.md)

---

## 🎯 Objetivo

Hasta ahora, todos los servicios del `docker-compose.yml` usaban imágenes **ya hechas** de Docker Hub (`image: mysql`, `image: python`...). Ahora Compose **fabrica su propia imagen** a partir de un Dockerfile tuyo, con **`build:`**.

El ejemplo es un servicio `node` que ejecuta un pequeño programa de **Node.js** (JavaScript).

---

## 1. `image:` vs `build:`

| | `image: mysql` | `build:` + `Dockerfile.node` |
|---|---|---|
| ¿De dónde sale la imagen? | Se **descarga** de Docker Hub | Se **construye** en tu PC con tu Dockerfile |
| ¿Quién escribió el Dockerfile? | Otra persona | **Tú** |
| Equivale a... | `docker pull mysql` + `docker run` | `docker build -f Dockerfile.node ...` + `docker run` |

> 💡 Es la unión de lo que viste en la [sección 8 del módulo 13](13-stack-python-mysql-phpmyadmin.md#8-docker-compose-vs-dockerfile): el **Dockerfile** fabrica la imagen (la receta) y **Compose** la usa (el pedido). Con `build:`, Compose hace **las dos cosas** con un solo `docker compose up -d`.

Sin Compose, harías esto a mano (como en el [módulo 09](09-dockerizar-script-python.md)):

```bash
docker build -f Dockerfile.node -t docker-curso-node .
docker run docker-curso-node
```

---

## 2. ⭐ Los archivos nuevos y lo mínimo que deben tener

Para esta lección se añadieron **4 archivos** y un servicio en el `docker-compose.yml`:

| Archivo | ¿Para qué sirve? | ¿Es obligatorio? |
|---------|------------------|------------------|
| `Dockerfile.node` | La receta para fabricar la imagen | ✅ Sí |
| `index.js` | El programa de Node.js que se ejecuta | ✅ Sí |
| `package.json` | La "ficha" del proyecto de Node.js | ✅ Sí, porque el Dockerfile hace `npm install` |
| `entrypoint_node.sh` | Script de arranque que ejecuta `index.js` | ❌ No, pero si el Dockerfile lo usa, tiene que estar bien hecho |
| `docker-compose.yml` (servicio `node`) | Le dice a Compose que construya la imagen | ✅ Sí |

### `index.js`: el programa

```javascript
console.log("Hola desde Node en mi Raspberry Pi");
```

**Mínimo:** cualquier código JavaScript válido. `console.log(...)` es el `print(...)` de Python: escribe un texto en pantalla.

### `package.json`: la ficha del proyecto

```json
{ "name": "app", "version": "1.0.0", "main": "index.js" }
```

Es el archivo que **todo proyecto de Node.js** tiene en su carpeta: describe el proyecto y apunta qué librerías necesita. `npm install` lo lee para instalar esas librerías.

| Campo | Qué significa |
|-------|---------------|
| `"name"` | Nombre del proyecto |
| `"version"` | Versión del proyecto |
| `"main"` | Archivo principal del proyecto |

**Mínimo:** un JSON vacío, **`{}`**. Lo comprobé: con `{}` la imagen se construye y funciona igual. Los tres campos son **descriptivos**: no hacen que se ejecute nada (quien ejecuta `index.js` es el `entrypoint_node.sh`).

> ⚠️ **Lo que no puede pasar es que falte.** Sin `package.json`, el `RUN npm install` falla y la imagen **no se construye**:
> ```
> npm error enoent Could not read package.json: Error: ENOENT: no such file or directory, open '/app/package.json'
> ```

> 💡 Al construir, `npm install` crea dentro de la imagen un archivo **`package-lock.json`**. Es normal: es la lista exacta de lo que instaló (aquí, nada, porque no hay librerías).

### `entrypoint_node.sh`: el script de arranque

```bash
#!/bin/sh
exec node index.js
```

| Línea | Qué significa |
|-------|---------------|
| `#!/bin/sh` | El **shebang**: le dice al sistema "este archivo se ejecuta con `/bin/sh`". |
| `exec node index.js` | Ejecuta tu programa con Node. `exec` hace que `node` **sustituya** al script, en vez de quedarse el script esperando detrás. |

**Mínimo:** las dos líneas. El `#!/bin/sh` es **obligatorio aquí**, porque el Dockerfile usa la forma exec `ENTRYPOINT ["./entrypoint_node.sh"]`, que ejecuta el archivo directamente, sin pasar por un shell. Lo comprobé: sin esa línea, el contenedor falla con:

```
exec ./entrypoint_node.sh: exec format error
```

> 💡 ¿Por qué en el [módulo 09](09-dockerizar-script-python.md) `entrypoint.sh` funcionaba sin shebang? Porque allí usaste la **forma shell** (`ENTRYPOINT ./entrypoint.sh`), que ejecuta el script a través de `sh`. Con la **forma exec** (`[...]`) no hay `sh` de por medio, y el archivo tiene que decir él mismo con qué se ejecuta.

Y como en el módulo 09, necesita **permiso de ejecución**: eso lo hace el `RUN chmod +x` del Dockerfile.

### `Dockerfile.node`: la receta

```dockerfile
FROM node:22-slim

COPY . /app

WORKDIR /app

RUN npm install

RUN chmod +x entrypoint_node.sh

ENTRYPOINT ["./entrypoint_node.sh"]
```

| Línea | Qué hace |
|-------|----------|
| `FROM node:22-slim` | Parte de la imagen oficial de **Node.js versión 22**, variante `slim` (más pequeña). Ya trae `node` y `npm` instalados. |
| `COPY . /app` | Copia **todo el contexto** (ver sección 4) a `/app` |
| `WORKDIR /app` | A partir de aquí, todo se hace en `/app` |
| `RUN npm install` | Instala las librerías que pida `package.json` (es el `pip install` de Node) |
| `RUN chmod +x entrypoint_node.sh` | Permiso de ejecución al script ([módulo 09](09-dockerizar-script-python.md#run-chmod-x-entrypointsh-permiso-de-ejecución)) |
| `ENTRYPOINT ["./entrypoint_node.sh"]` | Al arrancar el contenedor, ejecuta el script (forma exec) |

> 💡 **Lo mínimo absoluto para ejecutar `index.js`.** Lo comprobé con solo dos archivos, sin `package.json` ni script de arranque:
> ```dockerfile
> FROM node:22-slim
> COPY . /app
> WORKDIR /app
> CMD ["node", "index.js"]
> ```
> El `package.json`, el `npm install` y el `entrypoint_node.sh` hacen falta **solo porque tu Dockerfile los usa**.

---

## 3. El servicio `node` en `docker-compose.yml`

```yaml
services:
  node:
  #build = build, significa que se va a construir la imagen del contenedor a partir de un Dockerfile,
  # en este caso se va a construir la imagen del contenedor a partir del Dockerfile.node
    build:
      # context(debe ser una carpteta) = ruta del Dockerfile desde el cual se va a crear la imagen,
      # en este caso se va a buscar en la raiz "." de la carpeta
      # donde te encunetres al momento de ejecutar el docker compose up -d
      context: .
      # dockerfile = nombre del Dockerfile, en este caso se va a buscar el archivo Dockerfile.node
      dockerfile: Dockerfile.node
```

### Línea por línea

| Línea | Qué significa | En `docker build` |
|-------|---------------|-------------------|
| `build:` | "No descargues una imagen: **constrúyela**" (en lugar de `image:`) | `docker build` |
| `context: .` | La **carpeta** cuyos archivos puede usar el Dockerfile (`COPY`) | El `.` del final |
| `dockerfile: Dockerfile.node` | Qué Dockerfile usar, si no se llama `Dockerfile` | `-f Dockerfile.node` |

> 💡 Si tu archivo se llamara simplemente `Dockerfile`, bastaría con `build: .` (igual que `docker build .` sin `-f`).

### ⚠️ Ojo: revisión de tus comentarios

| Tu comentario | ¿Correcto? | Aclaración |
|---|---|---|
| `build` → "se construye la imagen a partir de un Dockerfile" | ✅ | |
| `context` → "debe ser una carpeta" | ✅ | |
| `context` → "ruta del Dockerfile" | ⚠️ A medias | El contexto es la carpeta con **los archivos que se envían al build** (lo que `COPY` puede copiar). El Dockerfile se busca **dentro** de esa carpeta, con el nombre de `dockerfile:`. |
| `.` = "la carpeta donde te encuentres al ejecutar `docker compose up -d`" | ❌ | Igual que con los volúmenes del [módulo 13](13-stack-python-mysql-phpmyadmin.md): `.` es **la carpeta del `docker-compose.yml`**. Lo comprobé ejecutando Compose desde una subcarpeta: el contexto siguió siendo la carpeta del proyecto. |
| `dockerfile` → "nombre del Dockerfile" | ✅ | |

---

## 4. ¿Qué crea Compose?

Al hacer `docker compose up -d`, Compose **construye la imagen** (la primera vez) y **crea el contenedor**:

| | Nombre | ¿Por qué ese nombre? |
|---|---|---|
| Imagen | `docker-curso-node:latest` | `<proyecto>-<servicio>`, porque no le diste otro |
| Contenedor | `docker-curso-node-1` | `<proyecto>-<servicio>-1`, porque no tiene `container_name` |

```bash
docker images docker-curso-node       # la imagen que construyó Compose
docker compose ps -a                  # node → Exited (0)
docker compose logs node              # Hola desde Node en mi Raspberry Pi
```

> ✅ **`Exited (0)` es lo normal.** Es un contenedor de **tarea**, como el del [módulo 09](09-dockerizar-script-python.md#por-qué-el-contenedor-se-detiene-enseguida): ejecuta `index.js`, escribe el mensaje y termina. El `0` significa "terminó sin errores". La salida se ve con `docker compose logs node`.

---

## 5. ⚠️ Ojo: si cambias `index.js`, hay que reconstruir

`COPY` hace una **foto** de tus archivos al construir. Compose construye la imagen **solo si no existe**; si ya existe, la reutiliza. Lo comprobé cambiando el mensaje de `v1` a `v2`:

| Comando | ¿Reconstruye? | Salida |
|---------|---------------|--------|
| `docker compose up -d` (primera vez) | ✅ Sí (no existía) | `v1` |
| *(cambio `index.js` a `v2`)* `docker compose up -d` | ❌ No: reutiliza la imagen vieja | `v1` 😕 |
| `docker compose up -d --build` | ✅ Sí | `v2` ✅ |

```bash
docker compose up -d --build     # reconstruye las imágenes con build: y recrea los contenedores
docker compose build             # solo reconstruye, sin arrancar
```

> 💡 Regla: **¿cambiaste el Dockerfile o algún archivo que copia?** → `--build`.

---

## 6. ⚠️ Ojo: `context: .` mete TODA la carpeta en la imagen

Como el contexto es la carpeta del proyecto y el Dockerfile hace `COPY . /app`, la imagen lleva **todo** lo que hay en `docker-curso/`. Lo comprobé dentro de tu imagen:

```bash
docker run --rm --entrypoint ls docker-curso-node -a /app
# .env  .git  CHEATSHEET.md  Dockerfile  docs  index.js  main.py  package.json ...
```

> 📝 **Nota:** entre lo copiado está **el `.env` con la contraseña de MySQL**. Para excluir archivos del build existe `.dockerignore` ([módulo 08](08-imagenes-y-dockerfile.md)); de momento, tenlo en cuenta si compartes la imagen.

---

## ⚠️ Errores comunes

| Error / síntoma | Causa | Solución |
|-----------------|-------|----------|
| `npm error enoent Could not read package.json` | Falta `package.json` en el contexto | Créalo; como mínimo `{}` |
| `exec ./entrypoint_node.sh: exec format error` | El script no tiene `#!/bin/sh` y el `ENTRYPOINT` es forma exec | Primera línea: `#!/bin/sh` |
| `exec: "./entrypoint_node.sh": permission denied` | Falta permiso de ejecución | `RUN chmod +x entrypoint_node.sh`, después del `COPY` |
| Cambié `index.js` y sale el mensaje viejo | Compose reutilizó la imagen ya construida | `docker compose up -d --build` |
| El servicio `node` aparece `Exited (0)` | Es un contenedor de tarea: terminó | Normal; mira la salida con `docker compose logs node` |

---

## ✅ Resumen

```yaml
services:
  node:
    build:
      context: .                    # carpeta del build (= el "." de docker build), desde el docker-compose.yml
      dockerfile: Dockerfile.node   # = docker build -f Dockerfile.node
```

| Archivo | Mínimo para funcionar |
|---------|-----------------------|
| `Dockerfile.node` | `FROM` + `COPY` + `WORKDIR` + `CMD`/`ENTRYPOINT` |
| `index.js` | Una línea de JavaScript: `console.log("...")` |
| `package.json` | `{}` (obligatorio si el Dockerfile hace `npm install`) |
| `entrypoint_node.sh` | `#!/bin/sh` + `exec node index.js` (+ `chmod +x` en el Dockerfile) |

```bash
docker compose up -d             # construye la imagen si no existe y crea el contenedor
docker compose up -d --build     # reconstruye (tras cambiar el código o el Dockerfile)
docker compose logs node         # ver la salida del programa
```

- **`image:`** descarga una imagen hecha; **`build:`** la fabrica con **tu** Dockerfile.
- La imagen se llama `<proyecto>-<servicio>` y el contenedor `<proyecto>-<servicio>-1`.
- Las rutas (`context: .`) son **desde la carpeta del `docker-compose.yml`**.
- Compose **no reconstruye solo**: tras cambiar archivos, usa **`--build`**.
- Con `ENTRYPOINT [...]` (forma exec), el script necesita **`#!/bin/sh`** y **`chmod +x`**.
