# 07 · Redes

[⬅ Anterior: Volúmenes](06-volumenes.md) · [Índice](../README.md) · [Siguiente: Imágenes y Dockerfile ➡](08-imagenes-y-dockerfile.md)

---

## 🎯 Objetivo

Entender cómo se comunican los contenedores entre sí y con el exterior, y crear redes propias.

---

## 1. ¿Para qué sirven las redes?

Una aplicación real suele tener varias piezas: por ejemplo, una **web** y una **base de datos**, cada una en su contenedor. Necesitan hablar entre ellas. Las **redes de Docker** deciden:

- **Quién puede hablar con quién.**
- **Cómo se encuentran** (por IP o por nombre).
- Si el contenedor tiene acceso a la red de tu PC o está aislado.

---

## 2. Ver las redes: `docker network ls`

```bash
docker network ls
```

```
NETWORK ID     NAME      DRIVER    SCOPE
a04f5845bce5   bridge    bridge    local
523ab3f0e81e   host      host      local
ed1a8de9b3ed   none      null      local
```

Docker crea estas tres redes al instalarse. Cada una usa un **driver** (tipo de red) distinto.

### Comandos de `docker network`

| Comando | Qué hace |
|---------|----------|
| `docker network ls` | Lista las redes |
| `docker network create NOMBRE` | Crea una red (driver `bridge` por defecto) |
| `docker network inspect NOMBRE` | Detalles: subred, contenedores conectados... |
| `docker network connect RED CONTENEDOR` | Conecta un contenedor ya creado a una red |
| `docker network disconnect RED CONTENEDOR` | Lo desconecta |
| `docker network rm NOMBRE` | Borra una red |
| `docker network prune` | Borra las redes sin usar |

---

## 3. Los tres drivers básicos

### 🌉 `bridge` (puente): el predeterminado

```
                Tu PC
┌──────────────────────────────────────┐
│   Red bridge (172.17.0.0/16)         │
│  ┌────────────┐    ┌────────────┐    │
│  │contenedor 1│◄──►│contenedor 2│    │
│  │172.17.0.2  │    │172.17.0.3  │    │
│  └────────────┘    └────────────┘    │
│         ▲  (solo se sale con -p)     │
└─────────┼────────────────────────────┘
          │ -p 8080:80
     localhost:8080
```

- Es la red que se usa si **no indicas ninguna**.
- Crea una **red privada interna**: cada contenedor recibe su propia IP (`172.17.x.x`).
- Desde fuera solo se accede con `-p`.

```bash
docker run -d -p 8080:80 --name web nginx     # usa la red bridge por defecto
docker inspect --format '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' web   # 172.17.0.2 (por ejemplo)
```

> ⚠️ En la red `bridge` **por defecto**, los contenedores solo se ven **por IP**, no por nombre. Por eso conviene crear **redes propias** (sección 4).

### 🏠 `host`: compartir la red de tu PC

- El contenedor **no tiene red propia**: usa directamente la red de tu computadora.
- Si nginx escucha en el puerto 80, estará en el **puerto 80 de tu PC**, sin necesidad de `-p` (de hecho, `-p` se ignora).
- Ventaja: máximo rendimiento. Desventaja: no hay aislamiento de red y pueden chocar puertos.
- Funciona plenamente en **Linux** (en Docker Desktop para Windows/Mac tiene limitaciones).

```bash
docker run -d --network host --name web-host nginx
# Abre http://localhost (puerto 80) → nginx responde, sin haber usado -p
```

### 🚫 `none` (driver `null`): sin red

- El contenedor queda **totalmente aislado**: solo tiene la interfaz interna `lo` (*loopback*, 127.0.0.1).
- No puede salir a internet ni hablar con otros contenedores.
- Útil para tareas que no deben tener red por seguridad (procesar archivos, cálculos...).

```bash
docker run -dit --network none --name aislado ubuntu
docker exec aislado cat /etc/hosts       # solo verás localhost
docker exec aislado apt-get update       # ❌ falla: no hay red
```

> 💡 La **red** se llama `none` y su **driver** se llama `null`. Al usarla escribes `--network none`.

### Comparación rápida

| Driver | Red propia | IP propia | Acceso desde tu PC | Ejemplo de uso |
|--------|-----------|-----------|--------------------|----------------|
| `bridge` | ✅ Sí (privada) | ✅ Sí | Con `-p` | Lo normal: casi todo |
| `host` | ❌ Usa la del PC | ❌ Usa la del PC | Directo, sin `-p` | Rendimiento, herramientas de red |
| `none` | ❌ Ninguna | ❌ Solo `127.0.0.1` | ❌ No | Aislamiento total |

---

## 4. Crear tu propia red

```bash
docker network create NOMBRE_RED
```

```bash
docker network create docker-curso
```

> ⚠️ **Ojo:** el nombre es solo `docker-curso`. No lleva `:red` ni nada parecido. Si no indicas driver, usa `bridge`. Para indicarlo: `docker network create -d bridge docker-curso`.

### ¿Por qué crear una red propia? ⭐

En una red creada por ti, Docker incluye un **DNS interno**: los contenedores se encuentran **por su nombre**. ¡Ya no hace falta saber la IP!

---

## 5. Asignar una red a un contenedor

Con el flag `--network` al crear el contenedor:

```bash
docker run -dit --network docker-curso ubuntu
```

### Ejemplo completo: dos contenedores que se hablan por nombre

```bash
# 1. Crear la red
docker network create docker-curso

# 2. Dos contenedores en esa red
docker run -dit --network docker-curso --name ubuntu-1 ubuntu
docker run -dit --network docker-curso --name ubuntu-2 ubuntu

# 3. ubuntu-1 busca a ubuntu-2 POR SU NOMBRE
docker exec ubuntu-1 getent hosts ubuntu-2
# 172.18.0.3      ubuntu-2      ← ¡lo encontró! 🎉

# 4. Ver quién está conectado a la red
docker network inspect docker-curso
```

> 💡 `getent hosts NOMBRE` traduce un nombre a su IP (viene incluido en ubuntu). Si prefieres `ping`, instálalo primero:
> `docker exec ubuntu-1 bash -c "apt-get update && apt-get install -y iputils-ping"` y luego `docker exec ubuntu-1 ping -c 3 ubuntu-2`

### Conectar un contenedor que ya existe

```bash
docker run -dit --name ubuntu-3 ubuntu               # está en la red bridge por defecto
docker network connect docker-curso ubuntu-3         # ahora también en docker-curso
docker exec ubuntu-3 getent hosts ubuntu-1           # ✅ ya se ven
```

### Caso real: web + base de datos

```bash
docker network create mi-app
docker run -d --network mi-app --name base-datos -e MYSQL_ROOT_PASSWORD=contraseña mysql
# Cualquier otro contenedor de la red "mi-app" se conecta a MySQL usando
# el host "base-datos" y el puerto 3306 (el interno). No hace falta -p para eso.
```

> 💡 `-p` solo hace falta para acceder **desde tu PC**. Entre contenedores de la misma red se usan los **puertos internos** directamente.

---

## ✅ Resumen

```bash
docker network ls                                    # listar
docker network create docker-curso                   # crear
docker run -dit --network docker-curso ubuntu        # asignar al crear
docker network connect docker-curso contenedor       # asignar a uno existente
docker network inspect docker-curso                  # ver detalles
```

- `bridge`: red privada (predeterminada). `host`: usa la red del PC. `none`: sin red.
- En redes **creadas por ti**, los contenedores se encuentran **por nombre**.

📝 **[Haz el quiz de este módulo](../quizzes/quiz-07-redes.md)**
