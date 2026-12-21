# 12 · Variables de entorno en Docker Compose

[⬅ Anterior: Volúmenes en Docker Compose](11-volumenes-en-docker-compose.md) · [Índice](../README.md) · [Siguiente: Un stack con Docker Compose ➡](13-stack-python-mysql-phpmyadmin.md)

---

## 🎯 Objetivo

Pasarle variables de entorno a un servicio con **`environment:`** (lo mismo que `-e` del [módulo 05](05-variables-de-entorno.md)), y guardar la contraseña en un archivo **`.env`** en vez de escribirla en el `docker-compose.yml`.

Con esto, el servicio `mysql` que se apagaba en el [módulo 11](11-volumenes-en-docker-compose.md) por fin **arranca**.

---

## 1. Repaso: `-e` en `docker run` = `environment:` en Compose

| | `docker run` | `docker-compose.yml` |
|---|---|---|
| Pasar una variable | `-e MYSQL_ROOT_PASSWORD=secreto` | `environment:`<br>`  - MYSQL_ROOT_PASSWORD=secreto` |
| Sacar la contraseña a un archivo | `--env-file archivo.env` | Archivo `.env` + `${MYSQL_ROOT_PASSWORD}` |

---

## 2. Nuestro `docker-compose.yml`

Lo nuevo de esta lección es el bloque `environment:` del servicio `mysql`:

```yaml
  mysql:
    image: mysql
    container_name: mysql
    ports:
      - "3312:3306"
    volumes:
      - "db-data:/var/lib/mysql"
    # environment = variables de entorno para el contenedor
    # el servicio de mysql necesita una variable de entorno para arrancar el
    # servicio, es por eso que cuando se hace el
    # docker compose up -d, y luego docker compose ps, no vemos el
    # contenedor de mysql corriendo, porque no tiene
    # la variable de entorno necesaria para arrancar el servicio
    environment:
      # poner la variable de entorno en el archivo .env(vive en el mismo directorio hay que crear el archivo) y
      # luego llamarla con ${NOMBRE_VARIABLE} es una buena práctica,
      # porque así no se expone la contraseña en el
      # archivo docker-compose.yml
      - MYSQL_ROOT_PASSWORD=${MYSQL_ROOT_PASSWORD}
```

Y el archivo **`.env`**, en la misma carpeta que el `docker-compose.yml`:

```bash
MYSQL_ROOT_PASSWORD=tu_contraseña
```

> ✅ Tus comentarios son correctos: MySQL no arrancaba porque le faltaba la variable, el `.env` va en la misma carpeta que el `docker-compose.yml`, y así la contraseña no queda escrita en el YAML.

### Línea por línea

| Línea | Qué significa |
|-------|---------------|
| `environment:` | "Estas son las variables de entorno del contenedor". Equivale a los `-e` de `docker run`. |
| `- MYSQL_ROOT_PASSWORD=...` | Una variable con el formato `NOMBRE=valor`. El nombre lo decide **la imagen** (lo dice su página de Docker Hub). |
| `${MYSQL_ROOT_PASSWORD}` | "Aquí pon el valor de la variable `MYSQL_ROOT_PASSWORD`". Compose lo busca en el archivo `.env`. |

---

## 3. ¿Cómo llega la contraseña al contenedor?

Son **dos pasos** distintos:

```
 .env                          docker-compose.yml                         contenedor mysql
┌─────────────────────────┐    ┌──────────────────────────────────────┐   ┌─────────────────────────┐
│ MYSQL_ROOT_PASSWORD=abc │ ─► │ - MYSQL_ROOT_PASSWORD=${MYSQL_ROOT_…}│ ─►│ MYSQL_ROOT_PASSWORD=abc │
└─────────────────────────┘ ①  └──────────────────────────────────────┘ ② └─────────────────────────┘
```

1. **Compose lee el `.env`** y **sustituye** cada `${...}` del YAML por su valor. Esto pasa en tu PC, antes de crear nada.
2. **Compose crea el contenedor** con las variables de `environment:`, ya con el valor puesto (como si hubieras escrito `-e MYSQL_ROOT_PASSWORD=abc`).

> 💡 **Analogía:** el `docker-compose.yml` es una carta con un hueco: "La contraseña es: ______". El `.env` es la hoja donde apuntaste la contraseña. Compose rellena el hueco antes de enviar la carta al contenedor.

### Ver el YAML ya relleno

```bash
docker compose config
```

Muestra el archivo **con los `${...}` ya sustituidos**. Así compruebas que Compose encontró la variable:

```yaml
    environment:
      MYSQL_ROOT_PASSWORD: tu_contraseña
```

> 💡 Fíjate en que `config` lo muestra como `NOMBRE: valor` en lugar de `- NOMBRE=valor`. Son **dos formas de escribir lo mismo**; las dos valen en el `environment:`.

---

## 4. Comprobar que MySQL ya funciona

```bash
docker compose up -d
docker compose ps                          # mysql ahora aparece "Up"
docker logs mysql                          # al final: "ready for connections"
docker exec mysql printenv MYSQL_ROOT_PASSWORD   # la variable SÍ está dentro del contenedor
docker exec -it mysql mysql -u root -p     # entra con la contraseña del .env (sal con: exit)
```

Como ahora MySQL arranca, el volumen `docker-curso_db-data` del [módulo 11](11-volumenes-en-docker-compose.md) **ya tiene datos**: la base de datos se guarda ahí.

---

## 5. ⚠️ Cosas a tener en cuenta

### Ojo 1: el `.env` no se pasa entero al contenedor

Solo llegan al contenedor las variables que **escribes en `environment:`**. Si en el `.env` pones otra variable (`OTRA=hola`) pero no la usas en el YAML, el contenedor **no la tiene**:

```bash
docker exec mysql printenv OTRA    # no muestra nada
```

El `.env` es para **Compose** (rellenar los `${...}`), no para el contenedor.

### Ojo 2: si Compose no encuentra la variable, la deja vacía

Si no hay `.env`, está en otra carpeta o el nombre está mal escrito, Compose **no da error**: solo avisa y pone un texto vacío.

```
level=warning msg="The \"MYSQL_ROOT_PASSWORD\" variable is not set. Defaulting to a blank string."
```

Y MySQL vuelve a apagarse como en el módulo 11. Si ves ese aviso, revisa que el `.env` esté **junto al `docker-compose.yml`** y que el nombre sea **idéntico** (mayúsculas incluidas).

### Ojo 3: cambiar la contraseña en el `.env` no cambia la de MySQL

MySQL usa `MYSQL_ROOT_PASSWORD` **solo la primera vez**, cuando el volumen `/var/lib/mysql` está vacío y crea la base de datos. Después, la contraseña queda guardada **dentro del volumen**.

Lo comprobé: con el volumen ya creado, cambié el `.env` de `clave1` a `clave2` e hice `docker compose up -d`:

| | Resultado |
|---|---|
| `docker compose up -d` | Recrea el contenedor (vio que la variable cambió) |
| `printenv MYSQL_ROOT_PASSWORD` | `clave2` (la variable sí cambió) |
| Entrar con `clave2` | ❌ `Access denied for user 'root'` |
| Entrar con `clave1` | ✅ Funciona: MySQL sigue con la contraseña vieja |

Es la consecuencia del [módulo 11](11-volumenes-en-docker-compose.md): el volumen **sobrevive** al contenedor, y con él la contraseña original. Con `docker compose down -v` el volumen se borra y MySQL vuelve a usar la variable, pero **se pierden todos los datos**.

### Ojo 4: el `.env` no debe subirse a GitHub

La idea del `.env` es que la contraseña **no esté en los archivos que compartes**. Tu `.gitignore` ya lo excluye, así que Git no lo sube:

```bash
git check-ignore -v .env    # .gitignore:3:.env   .env  ← está ignorado ✅
```

> ⚠️ El `.env` saca la contraseña **del YAML**, pero no la hace secreta del todo: quien tenga acceso a tu Docker la ve con `docker compose config` o `docker inspect mysql`.

---

## ⚠️ Errores comunes

| Error / síntoma | Causa | Solución |
|-----------------|-------|----------|
| `The "X" variable is not set. Defaulting to a blank string.` | Compose no encuentra `X` en el `.env` | `.env` junto al `docker-compose.yml`, nombre idéntico |
| `mysql` sale en `docker compose ps -a` como `Exited (1)` | La contraseña llegó vacía | `docker logs mysql`; revisa el `.env` con `docker compose config` |
| `Access denied for user 'root'` tras cambiar el `.env` | MySQL guardó la contraseña antigua en el volumen | Usa la contraseña antigua (o `down -v`, perdiendo los datos) |
| La variable no existe dentro del contenedor | Está en el `.env` pero no en `environment:` | Añádela en `environment:` |

---

## ✅ Resumen

```yaml
services:
  mysql:
    image: mysql
    environment:
      - MYSQL_ROOT_PASSWORD=${MYSQL_ROOT_PASSWORD}   # el valor sale del .env
```

```bash
# .env  (misma carpeta que docker-compose.yml, en .gitignore)
MYSQL_ROOT_PASSWORD=tu_contraseña
```

```bash
docker compose config                            # ver el YAML con los ${...} sustituidos
docker exec mysql printenv MYSQL_ROOT_PASSWORD   # ver la variable dentro del contenedor
```

- **`environment:`** = los `-e` de `docker run`: variables que recibe el contenedor.
- **`${NOMBRE}`** = un hueco que Compose rellena con el valor del **`.env`** antes de crear el contenedor.
- Al contenedor solo llegan las variables escritas en `environment:`, no todo el `.env`.
- Si falta la variable, Compose solo **avisa** y la deja vacía.
- MySQL usa la contraseña **solo la primera vez**; después vive en el volumen.
- El `.env` va en `.gitignore`: la contraseña no se sube a GitHub.
