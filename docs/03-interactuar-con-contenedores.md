# 03 · Interactuar con contenedores

[⬅ Anterior: Comandos básicos](02-comandos-basicos.md) · [Índice](../README.md) · [Siguiente: Puertos, logs e inspect ➡](04-puertos-logs-inspect.md)

---

## 🎯 Objetivo

Ejecutar comandos **dentro** de un contenedor que ya está corriendo y entender por qué algunos contenedores se apagan solos.

---

## 1. `docker exec`: ejecutar un comando dentro del contenedor

```bash
docker exec NOMBRE_CONTENEDOR COMANDO
```

El contenedor tiene que estar **en ejecución** (`Up` en `docker ps`).

```bash
docker exec mi-nginx ls                  # lista los archivos del directorio actual del contenedor
docker exec mi-nginx ls /etc             # lista /etc dentro del contenedor
docker exec mi-nginx touch archivo.txt   # crea un archivo vacío DENTRO del contenedor
docker exec mi-nginx ls                  # ahora aparece archivo.txt
```

> 💡 El archivo se crea **dentro del contenedor**, no en tu computadora. Si borras el contenedor, el archivo desaparece (para conservarlo están los [volúmenes](06-volumenes.md)).

---

## 2. `docker exec -it ... bash`: entrar al contenedor

En lugar de lanzar comandos de uno en uno, puedes **abrir una terminal dentro** del contenedor:

```bash
docker exec -it mi-nginx bash
```

Verás que cambia el *prompt*:

```
root@a3f1c9e2b7d4:/#      ← ¡ya estás DENTRO del contenedor!
root@a3f1c9e2b7d4:/# ls
root@a3f1c9e2b7d4:/# cat /etc/os-release
root@a3f1c9e2b7d4:/# exit                 ← sales y vuelves a tu PC
```

### ¿Qué hace cada flag?

| Flag | Nombre completo | Qué hace | ¿Qué pasa sin él? |
|------|-----------------|----------|-------------------|
| `-i` | `--interactive` | Mantiene **abierta la entrada** (STDIN): el contenedor puede "escuchar" lo que tecleas | Bash arranca pero no recibe tus comandos y termina |
| `-t` | `--tty` | Crea una **terminal "falsa"** (pseudo-TTY): da el *prompt*, colores y formato | Puedes escribir, pero sin *prompt* y todo se ve raro |
| `bash` | (el comando) | El programa que se ejecuta: una *shell* (intérprete de comandos) | — |

**Juntos** (`-it`) te dan una terminal interactiva normal.

> ⚠️ **Ojo:** se escribe en **minúsculas**: `-it`. En mayúsculas (`-IT`) no funciona.
>
> 💡 Algunas imágenes muy pequeñas (como `alpine`) no traen `bash`. Usa `sh`:
> ```bash
> docker exec -it mi-alpine sh
> ```

> 💡 Salir con `exit` (o `Ctrl + D`) **no detiene** el contenedor cuando entraste con `exec`; solo cierra tu sesión.

---

## 3. Contenedores "sin servicios" (¿por qué se apaga mi contenedor?)

Prueba esto:

```bash
docker run -d --name mi-ubuntu ubuntu
docker ps        # ❌ no aparece
docker ps -a     # aparece como "Exited (0)"
```

### ¿Por qué pasa?

> 🔑 **Un contenedor vive mientras su proceso principal esté vivo.**

- `nginx` o `mysql` son **servicios**: se quedan corriendo para siempre esperando peticiones, así que el contenedor sigue vivo.
- `ubuntu` por defecto solo ejecuta `bash`. Sin una terminal conectada, bash no tiene nada que hacer, **termina al instante**, y el contenedor se apaga con él.

### Solución: mantenerlo vivo con `-dit`

```bash
docker run -dit --name mi-ubuntu ubuntu
docker ps        # ✅ ahora sí está "Up"
docker exec -it mi-ubuntu bash
```

| Flag | Papel |
|------|-------|
| `-d` | En segundo plano |
| `-i` | Deja la entrada abierta → bash se queda "esperando" a que escribas |
| `-t` | Le da una terminal |

Bash cree que alguien lo va a usar y se queda esperando, así que el contenedor sigue encendido. Usaremos este truco mucho con `ubuntu` en los módulos de [volúmenes](06-volumenes.md) y [redes](07-redes.md).

---

## ✅ Resumen

```bash
docker exec mi-nginx ls                 # un comando suelto
docker exec mi-nginx touch archivo.txt  # crear archivo dentro
docker exec -it mi-nginx bash           # entrar con una terminal
docker run -dit --name mi-ubuntu ubuntu # mantener vivo un contenedor sin servicio
```

📝 **[Haz el quiz de este módulo](../quizzes/quiz-03-interactuar.md)**
