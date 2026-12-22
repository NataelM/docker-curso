# 14 · Docker Compose con `build`: tu propia imagen desde un Dockerfile

[⬅ Anterior: Un stack con Docker Compose](13-stack-python-mysql-phpmyadmin.md) · [Índice](../README.md) · [Siguiente: Kubernetes, tu primer Pod ➡](15-kubernetes-primer-pod.md)

---

## 🎯 Objetivo

Hasta ahora, todos los servicios del `docker-compose.yml` usaban imágenes **ya hechas** de Docker Hub (`image: mysql`, `image: python`...). Ahora Compose **fabrica su propia imagen** a partir de un Dockerfile tuyo, con **`build:`**.

El ejemplo es un servicio `node` que ejecuta un pequeño programa de **Node.js** (JavaScript).

---

## 1. `image:` vs `build:`

| | `image: mysql` | `build:` + `Dockerfile.node` |
|---|---|---|
| ¿De dónde sale la imagen? | Se **descarga** de Docker Hub | Se **construye** en tu PC con tu Dockerfile |
| Equivale a... | `docker pull mysql` + `docker run` | `docker build -f Dockerfile.node ...` + `docker run` |

Sin Compose, harías esto a mano (como en el [módulo 09](09-dockerizar-script-python.md)):

```bash
docker build -f Dockerfile.node -t docker-curso-node .
docker run docker-curso-node
```

Con `build:`, Compose hace **las dos cosas** con un solo `docker compose up -d`.

---

## 2. Los archivos nuevos

| Archivo | ¿Para qué sirve? |
|---------|------------------|
| `Dockerfile.node` | La receta para fabricar la imagen |
| `index.js` | El programa de Node.js que se ejecuta |
| `package.json` | La "ficha" del proyecto de Node.js (la lee `npm install`) |
| `entrypoint_node.sh` | Script de arranque que ejecuta `index.js` |
| `docker-compose.yml` (servicio `node`) | Le dice a Compose que construya la imagen |

### `index.js`: el programa

```javascript
console.log("Hola desde Node en mi Raspberry Pi");
```

`console.log(...)` es el `print(...)` de Python: escribe un texto en pantalla.

**Contenido mínimo:** al menos una instrucción, como este `console.log`. Si el archivo está **vacío**, el contenedor arranca y termina enseguida **sin mostrar nada** (`Exited (0)` y `docker compose logs node` vacío).

### `package.json`: la ficha del proyecto

```json
{ "name": "app", "version": "1.0.0", "main": "index.js" }
```

| Campo | Qué significa |
|-------|---------------|
| `"name"` | Nombre del proyecto |
| `"version"` | Versión del proyecto |
| `"main"` | Archivo principal del proyecto |

**Contenido mínimo:** un JSON válido; lo más corto es **`{}`**. Si el archivo está **vacío**, `RUN npm install` falla y la imagen **no se construye**, así que `docker compose up` se detiene:

```
npm error code EJSONPARSE
npm error JSON.parse Unexpected end of JSON input while parsing empty string
```

### `entrypoint_node.sh`: el script de arranque

```bash
#!/bin/sh
exec node index.js
```

| Línea | Qué significa |
|-------|---------------|
| `#!/bin/sh` | Le dice al sistema "este archivo se ejecuta con `/bin/sh`". |
| `exec node index.js` | Ejecuta tu programa con Node. |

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
| `FROM node:22-slim` | Parte de la imagen oficial de **Node.js versión 22**, variante `slim` (más pequeña). Ya trae `node` y `npm`. |
| `COPY . /app` | Copia los archivos del contexto a `/app` |
| `WORKDIR /app` | A partir de aquí, todo se hace en `/app` |
| `RUN npm install` | Instala lo que pida `package.json` (es el `pip install` de Node) |
| `RUN chmod +x entrypoint_node.sh` | Permiso de ejecución al script ([módulo 09](09-dockerizar-script-python.md#run-chmod-x-entrypointsh-permiso-de-ejecución)) |
| `ENTRYPOINT ["./entrypoint_node.sh"]` | Al arrancar el contenedor, ejecuta el script |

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

| Línea | Qué significa | En `docker build` |
|-------|---------------|-------------------|
| `build:` | Construir la imagen en lugar de descargarla (en lugar de `image:`) | `docker build` |
| `context: .` | La carpeta con los archivos que usa el build (`COPY`) | El `.` del final |
| `dockerfile: Dockerfile.node` | Qué Dockerfile usar | `-f Dockerfile.node` |

---

## 4. ¿Qué crea Compose?

Al hacer `docker compose up -d`, Compose **construye la imagen** y **crea el contenedor**:

| | Nombre |
|---|---|
| Imagen | `docker-curso-node:latest` (`<proyecto>-<servicio>`) |
| Contenedor | `docker-curso-node-1` (`<proyecto>-<servicio>-1`, porque no tiene `container_name`) |

```bash
docker images docker-curso-node       # la imagen que construyó Compose
docker compose ps -a                  # node → Exited (0)
docker compose logs node              # Hola desde Node en mi Raspberry Pi
```

El contenedor queda en `Exited (0)` porque es un contenedor de **tarea**, como el del [módulo 09](09-dockerizar-script-python.md#por-qué-el-contenedor-se-detiene-enseguida): ejecuta `index.js`, escribe el mensaje y termina.

---

## 5. Reconstruir la imagen: `--build`

Compose construye la imagen **solo si no existe**. Si cambias `index.js` (o cualquier archivo que copia el Dockerfile), hay que pedirle que la reconstruya:

| Comando | ¿Reconstruye? |
|---------|---------------|
| `docker compose up -d` (primera vez) | ✅ Sí (no existía) |
| `docker compose up -d` (con la imagen ya creada) | ❌ No: usa la imagen que ya tiene |
| `docker compose up -d --build` | ✅ Sí |

```bash
docker compose up -d --build     # reconstruye y recrea el contenedor
docker compose build             # solo reconstruye, sin arrancar
```

---

## ⚠️ Errores comunes

| Error / síntoma | Causa | Solución |
|-----------------|-------|----------|
| `npm error code EJSONPARSE` | `package.json` está vacío | Escribe al menos `{}` |
| `npm error enoent Could not read package.json` | Falta `package.json` | Créalo |
| `exec: "./entrypoint_node.sh": permission denied` | Falta permiso de ejecución | `RUN chmod +x entrypoint_node.sh`, después del `COPY` |
| `logs` vacío y `Exited (0)` | `index.js` está vacío | Escribe al menos un `console.log(...)` |
| Cambié `index.js` y sale el mensaje viejo | Compose usó la imagen ya construida | `docker compose up -d --build` |

---

## ✅ Resumen

```yaml
services:
  node:
    build:
      context: .                    # = el "." de docker build
      dockerfile: Dockerfile.node   # = docker build -f Dockerfile.node
```

| Archivo | Contenido mínimo |
|---------|------------------|
| `index.js` | Una instrucción: `console.log("...")` |
| `package.json` | `{}` (vacío no funciona) |

```bash
docker compose up -d             # construye la imagen si no existe y crea el contenedor
docker compose up -d --build     # reconstruye (tras cambiar el código o el Dockerfile)
docker compose logs node         # ver la salida del programa
```

- **`image:`** descarga una imagen hecha; **`build:`** la fabrica con **tu** Dockerfile.
- La imagen se llama `<proyecto>-<servicio>` y el contenedor `<proyecto>-<servicio>-1`.
- Compose **no reconstruye solo**: tras cambiar archivos, usa **`--build`**.
