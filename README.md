# 🐳 Curso de Docker: apuntes desde cero

Apuntes personales de un curso de Docker, escritos para **principiantes absolutos**.
Si llevas mucho tiempo sin tocar Docker, empieza por la sección [¿Vuelves después de mucho tiempo?](#-vuelves-después-de-mucho-tiempo).

---

## 📚 Índice del curso

| # | Módulo | Qué aprendes |
|---|--------|--------------|
| 01 | [Introducción a Docker](docs/01-introduccion.md) | Qué es Docker, imagen vs contenedor, máquina virtual vs contenedor |
| 02 | [Comandos básicos](docs/02-comandos-basicos.md) | `docker run`, `-p`, `--name`, `-d`, `ps`, `inspect`, `rm`, `prune` |
| 03 | [Interactuar con contenedores](docs/03-interactuar-con-contenedores.md) | `docker exec`, `-it`, contenedores sin servicios |
| 04 | [Puertos, logs e inspect](docs/04-puertos-logs-inspect.md) | `docker container port`, `docker logs`, `docker inspect` |
| 05 | [Variables de entorno](docs/05-variables-de-entorno.md) | `-e`, ejemplo con MySQL |
| 06 | [Volúmenes](docs/06-volumenes.md) | Persistir y compartir datos, `docker volume`, bind mounts |
| 07 | [Redes](docs/07-redes.md) | `docker network`, drivers `bridge`, `host`, `none` |
| 08 | [Imágenes y Dockerfile](docs/08-imagenes-y-dockerfile.md) | Crear tu primera imagen: `FROM`, `ENV`, `ARG`, `RUN`, `COPY`, `WORKDIR`, `CMD` vs `ENTRYPOINT`, `docker build` y `--build-arg`, etiquetas de versión, capas y caché |
| 09 | [Dockerizar un script de Python](docs/09-dockerizar-script-python.md) | `docker build -f`, varios Dockerfiles, `entrypoint.sh`, `chmod +x`, contenedores de tarea vs servicio |
| 10 | [Docker Compose](docs/10-docker-compose.md) | `docker-compose.yml`, YAML, `services`, `image`, `container_name`, `tty`, `docker compose up/ps/exec/logs/down`, red y DNS automáticos, `ports`, `networks` y redes `external` |
| 11 | [Volúmenes en Docker Compose](docs/11-volumenes-en-docker-compose.md) | Volúmenes administrados por ti (bind mounts) vs por Docker, declarar `volumes:`, qué borra `down` vs `down -v`, volúmenes anónimos |
| 12 | [Variables de entorno en Docker Compose](docs/12-variables-de-entorno-en-docker-compose.md) | `environment:`, archivo `.env` y `${VARIABLE}`, `docker compose config`, la contraseña de MySQL y el volumen |
| 13 | [Un stack: Python + MySQL + phpMyAdmin](docs/13-stack-python-mysql-phpmyadmin.md) | Qué es un stack, phpMyAdmin con `PMA_HOST`/`PMA_PORT`, `depends_on`, `platform`, carpeta compartida `.:/scripts`, contenedores huérfanos (`--remove-orphans`), **Docker Compose vs Dockerfile** |

📄 **[CHEATSHEET.md](CHEATSHEET.md)**: todos los comandos del curso en una sola página.

---

## 🗂️ Estructura del repositorio

```
docker-curso/
├── README.md          ← estás aquí (índice general)
├── CHEATSHEET.md      ← resumen rápido de comandos
├── docs/              ← la teoría, un archivo por módulo
├── docker-compose.yml ← stack python + redis + mysql + phpMyAdmin (módulos 10–13)
├── .env               ← contraseña de MySQL (módulo 12); está en .gitignore, no se sube
├── Dockerfile         ← mi primera imagen: nginx (módulo 08)
├── Dockerfile.python  ← imagen que ejecuta main.py (módulo 09)
├── entrypoint.sh      ← script de arranque de Dockerfile.python
└── main.py            ← script de Python
```

---

## 🔁 ¿Vuelves después de mucho tiempo?

1. Lee la [CHEATSHEET](CHEATSHEET.md) (5 minutos).
2. Repasa la sección **✅ Resumen** al final de cada módulo y relee los que no recuerdes.
3. Comprueba que Docker funciona:
   ```bash
   docker --version
   docker run hello-world
   ```
4. Sigue con el último módulo del índice.
