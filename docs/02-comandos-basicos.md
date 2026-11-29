# 02 · Comandos básicos

[⬅ Anterior: Introducción](01-introduccion.md) · [Índice](../README.md) · [Siguiente: Interactuar con contenedores ➡](03-interactuar-con-contenedores.md)

---

## 🎯 Objetivo

Crear, listar, inspeccionar y borrar contenedores.

---

## 1. `docker run`: crear y arrancar un contenedor

```bash
docker run [OPCIONES] IMAGEN[:VERSIÓN] [COMANDO]
```

`docker run` hace tres cosas:

1. Busca la imagen en tu computadora. Si no está, **la descarga** de Docker Hub.
2. **Crea** un contenedor a partir de esa imagen.
3. **Arranca** el contenedor.

```bash
docker run hello-world
docker run nginx          # sin versión usa la última (nginx:latest)
docker run nginx:1.25     # versión concreta
```

> ⚠️ Cada `docker run` crea un **contenedor nuevo**. Si lo ejecutas 3 veces, tendrás 3 contenedores.

---

## 2. El flag `-p`: publicar puertos

Un contenedor está aislado: aunque nginx escuche en el puerto 80 **dentro** del contenedor, tu navegador no puede llegar a él. Con `-p` "abres un hueco" desde tu computadora hacia el contenedor.

```bash
-p PUERTO_DE_MI_PC:PUERTO_DEL_CONTENEDOR
```

```
   Tu navegador                 Docker                  Contenedor
 localhost:8080  ──────────►  -p 8080:80  ──────────►  nginx (puerto 80)
   (IZQUIERDA)                                          (DERECHA)
```

| Lado | Significa | Ejemplo |
|------|-----------|---------|
| **Izquierdo** | Puerto en **tu computadora** (el que escribes en el navegador). Lo eliges tú. | `8080` |
| **Derecho** | Puerto **dentro del contenedor**. Lo decide la aplicación (nginx usa 80, MySQL 3306...). | `80` |

```bash
docker run -p 8080:80 nginx
# Abre http://localhost:8080 en el navegador
```

> 💡 **Truco para recordarlo:** "**afuera : adentro**".

---

## 3. `--name`: ponerle nombre al contenedor

Si no le pones nombre, Docker inventa uno aleatorio (como `quirky_einstein`). Con un nombre es mucho más fácil manejarlo después.

```bash
docker run -p ____:____ --name nombre_a_asignar nombre_imagen_a_tomar
```

```bash
docker run -p 8080:80 --name mi-nginx nginx
```

> ⚠️ El nombre debe ser **único**. Si ya existe un contenedor `mi-nginx` (aunque esté detenido), da error. Bórralo primero o usa otro nombre.

---

## 4. El flag `-d`: modo *detached* (segundo plano)

Sin `-d`, el contenedor **ocupa tu terminal**: ves sus mensajes y, si pulsas `Ctrl + C`, se detiene.
Con `-d` (*detached*, "separado"), el contenedor corre **en segundo plano** y te devuelve la terminal.

```bash
# SIN -d: la terminal queda "bloqueada" mostrando los logs de nginx
docker run -p 8080:80 --name nginx-primer-plano nginx

# CON -d: arranca en segundo plano y solo imprime el ID del contenedor
docker run -d -p 8080:80 --name mi-nginx nginx
# a3f1c9e2b7d4...   ← ID del contenedor
```

> 💡 Casi siempre usarás `-d` para servicios (servidores web, bases de datos...).

---

## 5. Listar contenedores: `docker ps`

```bash
docker ps        # contenedores EN EJECUCIÓN
docker ps -a     # TODOS los contenedores (también los detenidos)
```

> ⚠️ **Ojo:** el comando `docker ls` **no existe**. Los equivalentes "modernos" de `docker ps` son:
> ```bash
> docker container ls      # igual que docker ps
> docker container ls -a   # igual que docker ps -a
> ```

Ejemplo de salida:

```
CONTAINER ID   IMAGE   COMMAND                  STATUS         PORTS                  NAMES
a3f1c9e2b7d4   nginx   "/docker-entrypoint.…"   Up 2 minutes   0.0.0.0:8080->80/tcp   mi-nginx
```

| Columna | Significado |
|---------|-------------|
| `CONTAINER ID` | Identificador único (basta con escribir los primeros caracteres) |
| `IMAGE` | Imagen de la que salió |
| `STATUS` | `Up` = corriendo, `Exited` = detenido |
| `PORTS` | Puertos publicados con `-p` |
| `NAMES` | Nombre del contenedor |

---

## 6. Detener y arrancar

```bash
docker stop mi-nginx     # detiene el contenedor (no lo borra)
docker start mi-nginx    # vuelve a arrancar un contenedor detenido
docker restart mi-nginx  # stop + start
```

---

## 7. `docker inspect`: ver todos los detalles

```bash
docker inspect mi-nginx
```

Devuelve un JSON enorme con **toda** la información del contenedor: IP, puertos, volúmenes, variables de entorno, estado... Lo veremos más a fondo en el [módulo 04](04-puertos-logs-inspect.md).

---

## 8. Borrar contenedores

```bash
docker rm mi-nginx          # borra un contenedor DETENIDO
docker rm -f mi-nginx       # fuerza: lo detiene y lo borra
docker rm id1 id2 id3       # borra varios a la vez
```

### `prune`: limpieza masiva 🧹

> ⚠️ **Ojo:** `docker prune` a secas **no existe**. Siempre va acompañado de qué quieres limpiar:

```bash
docker container prune   # borra TODOS los contenedores detenidos
docker image prune       # borra imágenes "huérfanas" (sin etiqueta)
docker volume prune      # borra volúmenes que no usa ningún contenedor
docker network prune     # borra redes que no usa ningún contenedor
docker system prune      # todo lo anterior junto (menos los volúmenes)
```

Docker te pedirá confirmación (`y/N`). Añade `-f` para no preguntar.

> 🚨 `prune` **no se puede deshacer**. Revisa antes con `docker ps -a`.

---

## ✅ Resumen

```bash
docker run -d -p 8080:80 --name mi-nginx nginx   # crear y arrancar
docker ps / docker ps -a                         # listar
docker stop / start mi-nginx                     # detener / arrancar
docker inspect mi-nginx                          # detalles
docker rm -f mi-nginx                            # borrar
docker container prune                           # limpiar detenidos
```

📝 **[Haz el quiz de este módulo](../quizzes/quiz-02-comandos-basicos.md)**
