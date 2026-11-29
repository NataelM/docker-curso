# 04 · Puertos, logs e inspect

[⬅ Anterior: Interactuar con contenedores](03-interactuar-con-contenedores.md) · [Índice](../README.md) · [Siguiente: Variables de entorno ➡](05-variables-de-entorno.md)

---

## 🎯 Objetivo

Repasar los puertos y aprender a **diagnosticar** un contenedor: ver qué puertos tiene, qué está imprimiendo y toda su configuración.

---

## 1. Puertos (repaso)

```bash
docker run -d -p PUERTO_PC:PUERTO_CONTENEDOR IMAGEN
```

```bash
docker run -d -p 8080:80 --name web1 nginx
docker run -d -p 8081:80 --name web2 nginx   # mismo puerto interno, distinto externo
```

Puedes tener **muchos contenedores usando el mismo puerto interno** (80), pero cada uno necesita un **puerto distinto en tu PC** (8080, 8081...).

> ⚠️ Si el puerto de tu PC ya está ocupado verás un error como:
> `Bind for 0.0.0.0:8080 failed: port is already allocated` → elige otro puerto de la izquierda.

### Ver los puertos de un contenedor

```bash
docker container port web1
```

```
80/tcp -> 0.0.0.0:8080
```

Se lee: "el puerto **80** del contenedor está publicado en el puerto **8080** de mi PC".

> 💡 También lo ves en la columna `PORTS` de `docker ps`.

---

## 2. Logs: `docker logs`

Los *logs* son los mensajes que imprime la aplicación del contenedor (errores, peticiones recibidas, etc.). Son lo **primero que hay que mirar cuando algo falla**.

```bash
docker logs web1               # muestra todo lo que ha impreso
docker logs -f web1            # "follow": sigue mostrando en tiempo real (Ctrl + C para salir)
docker logs --tail 20 web1     # solo las últimas 20 líneas
docker logs -t web1            # añade la fecha y hora a cada línea
```

> 💡 Prueba: ejecuta `docker logs -f web1`, recarga `http://localhost:8080` en el navegador y verás aparecer cada petición.

---

## 3. Inspect: `docker inspect`

Muestra **toda** la configuración del contenedor en formato JSON.

```bash
docker inspect web1
```

Datos útiles que encontrarás:

| Sección del JSON | Qué contiene |
|------------------|--------------|
| `State` | Si está corriendo, código de salida, fecha de inicio |
| `Config.Env` | Variables de entorno |
| `NetworkSettings` | IP, redes, puertos |
| `Mounts` | Volúmenes conectados |
| `Config.Image` | Imagen de origen |

### Filtrar solo lo que te interesa (`--format`)

El JSON es enorme; puedes pedir un solo dato:

```bash
docker inspect --format '{{.State.Status}}' web1                               # running
docker inspect --format '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' web1   # IP del contenedor
docker inspect --format '{{range .Mounts}}{{.Source}} -> {{.Destination}}{{end}}' web1   # volúmenes
```

O combinarlo con `grep`:

```bash
docker inspect web1 | grep '"IPAddress"'
```

> 💡 `docker inspect` también funciona con **imágenes**, **volúmenes** y **redes**:
> `docker inspect nginx`, `docker volume inspect ...`, `docker network inspect ...`

---

## ✅ Resumen

```bash
docker container port web1    # ¿qué puertos tiene?
docker logs -f web1           # ¿qué está pasando?
docker inspect web1           # ¿cómo está configurado?
```

📝 **[Haz el quiz de este módulo](../quizzes/quiz-04-puertos-logs.md)**
