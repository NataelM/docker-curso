# 11 · Volúmenes en Docker Compose

[⬅ Anterior: Docker Compose](10-docker-compose.md) · [Índice](../README.md) · [Siguiente: Variables de entorno en Docker Compose ➡](12-variables-de-entorno-en-docker-compose.md)

---

## 🎯 Objetivo

Usar en `docker-compose.yml` los dos tipos de volumen del [módulo 06](06-volumenes.md):

- **Volumen administrado por ti** (*bind mount*): un archivo o una carpeta **de tu PC** compartida con el contenedor.
- **Volumen administrado por Docker** (volumen con nombre): Docker guarda los datos en su propio almacén, y **sobreviven aunque borres el contenedor**.

Y entender **qué borra y qué no** cada comando de Compose (`stop`, `down`, `down -v`).

---

## 1. Repaso: los dos tipos de volumen

| | Administrado **por ti** (bind mount) | Administrado **por Docker** (volumen con nombre) |
|---|---|---|
| ¿Dónde están los datos? | En una carpeta o archivo **de tu PC** que tú eliges | En el almacén de Docker: `/var/lib/docker/volumes/...` |
| ¿Cómo se escribe? | Empieza por **una ruta**: `./main.py`, `./datos`, `/home/...` | Empieza por **un nombre**: `db-data` |
| ¿Para qué se usa? | Compartir **tus archivos** (código, configuración) con el contenedor y ver los cambios al momento | Guardar **datos del programa** (bases de datos...) para que no se pierdan |
| ¿Hay que declararlo al final del archivo? | ❌ No | ✅ Sí, en `volumes:` de la raíz |
| ¿`docker compose down -v` lo borra? | ❌ Nunca: son tus archivos | ✅ Sí |
| En `docker run` | `-v "$(pwd)/main.py":/main.py` | `-v db-data:/var/lib/mysql` |

> 🔑 **La regla para distinguirlos:** mira lo que hay **antes de los dos puntos**.
> - Si es una **ruta** (empieza por `./`, `../` o `/`), es un **bind mount**.
> - Si es un **nombre** sin barras, es un **volumen de Docker**.

---

## 2. Nuestro `docker-compose.yml`

Lo nuevo de esta lección son los `volumes:` de `ubuntu`, el servicio `mysql` y el bloque `volumes:` de la raíz:

```yaml
services:
  # El nombre del servicio es ubuntu y es asignado por el usuario
  ubuntu:
    # La imagen que se va a utilizar para crear el contenedor
    image: ubuntu:latest
    # El nombre que se le va a dar al contenedor (reemplaza el nombre cuando hacemos docker run -dit --name nombre_container ubuntu:latest)
    container_name: ubuntu
    # generar una terminal interactiva para el contenedor
    tty: true
    # volumen administrado por mi (archivos propios)
    # volumes = carpetas compartidas entre el contenedor y la PC, se puede usar para compartir archivos entre el contenedor y la PC
    # el primer valor es la ruta de la carpeta en la PC, ":" el segundo valor es la ruta de la carpeta en el contenedor
    volumes:
      - "./main.py:/main.py"

  nginx:
    image: nginx
    container_name: nginx
    # ports = puertas de TU PC hacia el contenedor ("HOST:CONTENEDOR")
    # solo sirven para entrar desde fuera (navegador), NO para hablar entre contenedores
    ports:
      - "80:80"
      - "443:443"
    networks:
      # networks = a qué redes se conecta este contenedor (para hablar con otros contenedores)
      # el nombre de esta red es el que se define en el bloque networks, si no se define una red, docker-compose crea una red por defecto
      # en este caso docker-curso es el nombre de la red que se define/usa abajo en el bloque de networks
      - docker-curso

  # se pueden agregar mas sevicios, solo es necesario agregar
  #un nombre de servicio en la misma identación
  redis:
    image: redis
    container_name: redis
    ports:
      - "6379:6379"

  mysql:
    image: mysql
    container_name: mysql
    ports:
      - "3312:3306"
    # volumens administrados por docker (volúmenes de docker)
    # los volúmenes de docker son administrados por docker, se pueden usar para guardar datos de manera persistente, aunque se borre el contenedor, los datos se mantienen
    # el primer valor es el nombre del volumen, ":" el segundo valor es la ruta de la carpeta en el contenedor
    # en este caso el volumen se llama "db-data" que fue establecido en el bloque de volumes, y se va a crear un volumen llamado "db-data" en docker
    volumes:
      - "db-data:/var/lib/mysql"

volumes:
  # aqui van los nombres de los volúmenes que se van a utilizar, si no se define un volumen, docker-compose crea un volumen por defecto
  # en este caso el volumen se llama "db-data" y se va a crear un volumen llamado "db-data" en docker
  db-data:

# se pueden agregar redes
networks:
  # aqui va el nombre de la red que se va a utilizar,
  # se puede asignar una red ya existente dentro de docker (docker network ls)
  # en este caso docker-curso es una red ya existente en nuestro docker
  docker-curso:
    # external significa que la red ya existe y no se va a crear una nueva red, si se pone false se va a crear una nueva red
    external: true
```

> 💡 Quitaste la línea `version: "3"`. Bien hecho: estaba obsoleta ([módulo 10](10-docker-compose.md)).

### Línea por línea (lo nuevo)

| Clave | Qué hace | Equivalente en `docker run` |
|-------|----------|-----------------------------|
| `volumes: - "./main.py:/main.py"` (en `ubuntu`) | **Bind mount**: tu `main.py` aparece dentro del contenedor como `/main.py` | `-v "$(pwd)/main.py":/main.py` |
| `ports: - "3312:3306"` (en `mysql`) | MySQL escucha en el `3306` del contenedor; desde tu PC entras por el `3312` | `-p 3312:3306` |
| `volumes: - "db-data:/var/lib/mysql"` (en `mysql`) | **Volumen de Docker**: la carpeta de datos de MySQL se guarda en el volumen `db-data` | `-v db-data:/var/lib/mysql` |
| `volumes:` + `db-data:` (en la raíz) | **Declara** el volumen para que Compose lo cree | `docker volume create db-data` |

Así, los servicios nuevos equivalen aproximadamente a:

```bash
docker run -d -t --name ubuntu -v "$(pwd)/main.py":/main.py ubuntu:latest
docker volume create docker-curso_db-data
docker run -d --name mysql -p 3312:3306 -v docker-curso_db-data:/var/lib/mysql mysql
```

---

> 📝 **Nota:** el servicio `mysql` se apaga nada más arrancar (`Exited (1)`), porque la imagen de MySQL necesita la variable `MYSQL_ROOT_PASSWORD` ([módulo 05](05-variables-de-entorno.md)). Por eso, de momento, el volumen `docker-curso_db-data` existe pero **está vacío**. Esto no afecta a lo que se ve en esta lección; se resuelve en el [módulo 12](12-variables-de-entorno-en-docker-compose.md).

---

## 3. Volumen administrado por ti (bind mount)

```yaml
    volumes:
      - "./main.py:/main.py"
#         │         └── ruta DENTRO del contenedor
#         └──────────── ruta en TU PC
```

| Parte | Significado |
|-------|-------------|
| `./main.py` | Ruta **en tu PC**. `./` = **la carpeta donde está el `docker-compose.yml`**, así que es `docker-curso/main.py` |
| `:` | Separa los dos lados |
| `/main.py` | Dónde aparece **dentro del contenedor** |

> 💡 **Ventaja frente a `docker run`:** en el [módulo 06](06-volumenes.md) escribías `"$(pwd)/carpeta"`. En Compose basta con `./`, y siempre se refiere a la carpeta del `docker-compose.yml`, estés donde estés.

> ⚠️ **Ojo con tu comentario** *"volumes = carpetas compartidas..."*: no solo carpetas. Como en tu caso, también puedes compartir **un solo archivo**.

### Los cambios se ven al momento

Es **el mismo archivo**, no una copia. Si lo editas en tu PC, el contenedor ve el cambio al instante, sin reiniciar nada. Lo comprobé añadiendo una línea a `main.py` desde el PC:

```bash
docker compose exec ubuntu cat /main.py
# print('hola mundo')
# print('cambio')          ← la línea que añadí en el PC
```

> 🆚 Es justo lo contrario que `COPY` en un Dockerfile ([módulo 08](08-imagenes-y-dockerfile.md)). `COPY` hace una **copia** dentro de la imagen al construirla; si luego cambias el archivo, la imagen no se entera hasta que hagas otro `docker build`.

### ⚠️ Ojo 1: si la ruta de tu PC no existe, Docker crea una carpeta

Si te equivocas al escribir la ruta (por ejemplo `./mian.py`), Docker **no da error**: crea una **carpeta vacía** con ese nombre, y además **de root**. Lo comprobé con `./noexiste.py`:

```bash
ls -ld noexiste.py
# drwxr-xr-x 2 root root ... noexiste.py      ← ¡una carpeta, no un archivo!
```

Si te aparece una carpeta rara en el proyecto, revisa la ruta del `docker-compose.yml`. Para borrarla necesitas `sudo rm -r nombre`, porque es de root.

### ⚠️ Ojo 2: compartir un archivo suelto vs una carpeta

Algunos programas guardan creando un **archivo nuevo** que sustituye al anterior, en vez de modificar el que ya existía. Con un **archivo suelto** compartido, el contenedor **se queda con la versión vieja**. Lo comprobé reemplazando `main.py` con `mv`:

| Montaje | ¿Ve el archivo reemplazado? |
|---------|-----------------------------|
| `"./main.py:/main.py"` (archivo) | ❌ Sigue viendo el contenido viejo, hasta hacer `docker compose restart ubuntu` |
| `"./:/carpeta"` (carpeta) | ✅ Ve el contenido nuevo al momento |

> 💡 Por eso es habitual compartir la **carpeta** del proyecto (`"./:/app"`) en vez de archivos sueltos. Si compartes un archivo y "no ve tus cambios", prueba con `restart`.

---

## 4. Volumen administrado por Docker (volumen con nombre)

```yaml
services:
  mysql:
    volumes:
      - "db-data:/var/lib/mysql"   # ① DENTRO del servicio: "usa el volumen db-data aquí"

volumes:                           # ② EN LA RAÍZ: "estos son los volúmenes del proyecto"
  db-data:
```

Funciona **igual que `networks:`** ([módulo 10](10-docker-compose.md)), con dos partes:

| Dónde | Qué hace | Parecido a... |
|-------|----------|---------------|
| ① Dentro de un servicio | Monta el volumen en una carpeta del contenedor | `docker run -v db-data:/var/lib/mysql` |
| ② En la raíz | **Declara** el volumen: Compose lo crea si no existe | `docker volume create db-data` |

`db-data:` termina en dos puntos y no lleva nada debajo. Es normal: significa "un volumen con las opciones por defecto".

### ¿Por qué `/var/lib/mysql`?

Es la carpeta donde **MySQL guarda sus bases de datos** dentro del contenedor. La imagen lo indica:

```bash
docker image inspect mysql --format '{{json .Config.Volumes}}'
# {"/var/lib/mysql":{}}
```

Cada imagen tiene su carpeta de datos (PostgreSQL usa `/var/lib/postgresql/data`, por ejemplo); se mira en su documentación de Docker Hub. Si montas el volumen en otra carpeta, los datos **no** se guardan en él.

### ⚠️ Ojo: el volumen NO se llama `db-data`

Tu comentario dice *"se va a crear un volumen llamado db-data en docker"*. Igual que con las redes, Compose le pone delante el **nombre del proyecto**:

```bash
docker volume ls
# DRIVER    VOLUME NAME
# local     docker-curso_db-data      ← <proyecto>_<volumen>
```

En el archivo lo sigues llamando `db-data`; el nombre largo es el que ves con los comandos `docker volume ...`.

| En la raíz escribes... | Volumen en Docker | ¿Lo crea Compose? | ¿`down -v` lo borra? |
|------------------------|-------------------|-------------------|----------------------|
| `db-data:` | `docker-curso_db-data` | ✅ | ✅ |
| `db-data:` + `name: mis-datos` | `mis-datos`, exactamente ese nombre | ✅ | ✅ |
| `db-data:` + `external: true` | `db-data`: **ya debe existir** (creado con `docker volume create`) | ❌ | ❌ |

Con `external: true`, si el volumen no existe, `up` falla con `external volume "db-data" not found`. Por ejemplo, para reutilizar el volumen `docker-curso` que creaste en el [módulo 06](06-volumenes.md):

```yaml
volumes:
  docker-curso:
    external: true
```

### ⚠️ Ojo: no existe un "volumen por defecto"

Tu comentario del bloque `volumes:` dice *"si no se define un volumen, docker-compose crea un volumen por defecto"*. No es así: con las redes sí existe `default`, pero con los volúmenes **no**. Si usas un volumen en un servicio y **olvidas declararlo** en la raíz, Compose da error:

```
service "mysql" refers to undefined volume db-data: invalid compose project
```

### ¿Dónde están los datos de verdad?

```bash
docker volume inspect docker-curso_db-data --format '{{.Mountpoint}}'
# /var/lib/docker/volumes/docker-curso_db-data/_data
```

Esa carpeta es de Docker y **no se toca a mano**: hace falta `sudo`, y puedes romper los datos. Para ver qué hay dentro, usa un contenedor temporal:

```bash
docker run --rm -v docker-curso_db-data:/datos:ro alpine ls -A /datos
```

Crea un contenedor de `alpine` que se borra al terminar (`--rm`), monta el volumen en `/datos` en modo solo lectura (`:ro`) y lista su contenido. Ahora mismo no imprime nada, porque el volumen está vacío.

---

## 5. ⭐ ¿Qué se borra con `down`? (lo que observaste)

Tu observación es **correcta**: después de `docker compose down`, los contenedores desaparecieron, pero el volumen `docker-curso_db-data` **siguió existiendo**.

```bash
docker compose down
docker compose ps -a     # ya no hay contenedores
docker volume ls         # docker-curso_db-data sigue ahí
```

Si vuelves a hacer `docker compose up -d`, el contenedor nuevo usa **el mismo volumen**, con los datos que tuviera. Lo comprobé con un MySQL de prueba: los datos que guardé antes del `down` seguían ahí después del `up`. Solo desaparecieron con `down -v`.

### Qué borra cada comando

| | `stop` | `down` | `down -v` |
|---|---|---|---|
| Contenedores | ⏸️ Los detiene (siguen existiendo) | 🗑️ Los borra | 🗑️ Los borra |
| Red `<proyecto>_default` | ✅ Se queda | 🗑️ La borra | 🗑️ La borra |
| **Volúmenes con nombre** (`db-data`) | ✅ Se quedan | ✅ **Se quedan** | 🗑️ **Los borra** 🚨 |
| Volúmenes anónimos (ver abajo) | ✅ Se quedan | ✅ Se quedan | 🗑️ Solo los de los contenedores que borra en ese momento |
| Redes y volúmenes `external: true` | ✅ | ✅ | ✅ Nunca los toca |
| Archivos de un **bind mount** (`./main.py`) | ✅ | ✅ | ✅ Nunca: son tus archivos |

> 🔑 **Contenedores = desechables. Volúmenes = permanentes**, salvo que pidas borrarlos con `-v`. Por eso puedes hacer `down` y `up` todas las veces que quieras sin perder la base de datos.
>
> 🚨 `docker compose down -v` es **la forma más rápida de perder tus datos**. Úsalo solo cuando quieras empezar de cero.

---

## 6. El volumen "raro" de tu `docker volume ls`: volúmenes anónimos

En tu equipo también apareció esto:

```bash
docker volume ls
# local     74150dd241da5ad0d8c757ea7683cbcc4210e821a1f6263abfe47f01111f75ec
```

Es un **volumen anónimo**: no tiene nombre, solo un identificador aleatorio. Se crea así:

1. La imagen de MySQL **declara** que `/var/lib/mysql` debe ser un volumen (lo viste arriba con `docker image inspect`).
2. Si al crear el contenedor **no le montas ningún volumen** en esa carpeta, Docker crea uno **anónimo** automáticamente.

El tuyo se creó hoy a las 17:34, unos minutos antes que `docker-curso_db-data` (17:43). Lo más probable es que venga de un primer `up` del servicio `mysql` **antes de que le añadieras `volumes:`**. También está vacío.

> ⚠️ **Los volúmenes anónimos se quedan huérfanos.** En mi prueba, uno de ellos sobrevivió a `down` **y también a `down -v`**: el `-v` solo borra los anónimos de los contenedores que está borrando **en ese momento**, y ese contenedor ya se había borrado en el `down` anterior.

Para borrarlo, cuando quieras:

```bash
docker volume rm 74150dd241da5ad0d8c757ea7683cbcc4210e821a1f6263abfe47f01111f75ec
```

> 💡 También existe `docker volume prune`, que borra **todos** los volúmenes anónimos que no use ningún contenedor. Es cómodo, pero revisa antes `docker volume ls`.

> 💡 **Moraleja:** con imágenes de bases de datos, **monta siempre un volumen con nombre** en su carpeta de datos. Así sabes dónde están tus datos y no se acumulan volúmenes anónimos.

---

## ⚠️ Errores comunes

| Error / síntoma | Causa | Solución |
|-----------------|-------|----------|
| `service "mysql" refers to undefined volume db-data` | El volumen se usa pero no está declarado en la raíz | Añade `volumes: db-data:` al final del archivo |
| `external volume "X" not found` | `external: true` pero el volumen no existe | `docker volume create X` |
| Aparece en tu proyecto una **carpeta** vacía de root con nombre de archivo | La ruta del bind mount estaba mal escrita y Docker creó una carpeta | Corrige la ruta; borra la carpeta con `sudo rm -r` |
| El contenedor no ve los cambios de un archivo compartido | El editor reemplazó el archivo y el contenedor sigue con el viejo | `docker compose restart SERVICIO`, o comparte la carpeta en vez del archivo |
| Los datos de la base de datos desaparecieron | Hiciste `down -v`, o el volumen no estaba en la carpeta de datos correcta | Usa solo `down`; revisa la ruta (`/var/lib/mysql`) |

---

## ✅ Resumen

```yaml
services:
  app:
    volumes:
      - "./carpeta:/app"            # bind mount: RUTA de tu PC → empieza por ./ o /
  db:
    volumes:
      - "db-data:/var/lib/mysql"    # volumen de Docker: NOMBRE → hay que declararlo abajo

volumes:
  db-data:                          # se crea como <proyecto>_db-data
```

```bash
docker compose down        # borra contenedores y red; los volúmenes SE QUEDAN
docker compose down -v     # 🚨 también borra los volúmenes (y los datos)
docker volume ls           # ver volúmenes
docker run --rm -v VOLUMEN:/datos:ro alpine ls -A /datos   # mirar dentro de un volumen
```

- **Administrado por ti (bind mount):** una **ruta** de tu PC. Es el mismo archivo, así que los cambios se ven al momento. Nunca lo borra Compose.
- **Administrado por Docker (volumen con nombre):** un **nombre**, declarado en `volumes:` de la raíz. Se llama `<proyecto>_<volumen>` y sobrevive a `down`.
- **`down` conserva los volúmenes; `down -v` los borra.** Los contenedores son desechables y los datos no.
- Si una imagen declara un volumen y no le montas nada, Docker crea un **volumen anónimo** que puede quedarse huérfano.
