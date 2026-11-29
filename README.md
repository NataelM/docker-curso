# 🐳 Curso de Docker: apuntes desde cero

Apuntes personales de un curso de Docker, escritos para **principiantes absolutos**.
Si llevas mucho tiempo sin tocar Docker, empieza por la sección [¿Vuelves después de mucho tiempo?](#-vuelves-después-de-mucho-tiempo).

---

## 📚 Índice del curso

| # | Módulo | Qué aprendes | Quiz |
|---|--------|--------------|------|
| 01 | [Introducción a Docker](docs/01-introduccion.md) | Qué es Docker, imagen vs contenedor, máquina virtual vs contenedor | [Quiz 01](quizzes/quiz-01-introduccion.md) |
| 02 | [Comandos básicos](docs/02-comandos-basicos.md) | `docker run`, `-p`, `--name`, `-d`, `ps`, `inspect`, `rm`, `prune` | [Quiz 02](quizzes/quiz-02-comandos-basicos.md) |
| 03 | [Interactuar con contenedores](docs/03-interactuar-con-contenedores.md) | `docker exec`, `-it`, contenedores sin servicios | [Quiz 03](quizzes/quiz-03-interactuar.md) |
| 04 | [Puertos, logs e inspect](docs/04-puertos-logs-inspect.md) | `docker container port`, `docker logs`, `docker inspect` | [Quiz 04](quizzes/quiz-04-puertos-logs.md) |
| 05 | [Variables de entorno](docs/05-variables-de-entorno.md) | `-e`, ejemplo con MySQL | [Quiz 05](quizzes/quiz-05-variables-entorno.md) |
| 06 | [Volúmenes](docs/06-volumenes.md) | Persistir y compartir datos, `docker volume`, bind mounts | [Quiz 06](quizzes/quiz-06-volumenes.md) |
| 07 | [Redes](docs/07-redes.md) | `docker network`, drivers `bridge`, `host`, `none` | [Quiz 07](quizzes/quiz-07-redes.md) |
| 08 | [Imágenes y Dockerfile](docs/08-imagenes-y-dockerfile.md) | Crear tu primera imagen con `FROM` y `RUN`, `docker build` | [Quiz 08](quizzes/quiz-08-imagenes-dockerfile.md) |

📄 **[CHEATSHEET.md](CHEATSHEET.md)**: todos los comandos del curso en una sola página.

---

## 🗂️ Estructura del repositorio

```
docker-curso/
├── README.md          ← estás aquí (índice general)
├── CHEATSHEET.md      ← resumen rápido de comandos
├── docs/              ← la teoría, un archivo por módulo
├── quizzes/           ← preguntas de repaso (respuestas ocultas)
├── Dockerfile         ← mi primera imagen (módulo 08)
└── main.py            ← script de prueba en Python
```

---

## 🔁 ¿Vuelves después de mucho tiempo?

1. Lee la [CHEATSHEET](CHEATSHEET.md) (5 minutos).
2. Haz los quizzes **sin mirar las respuestas**. Los módulos donde falles son los que debes releer.
3. Comprueba que Docker funciona:
   ```bash
   docker --version
   docker run hello-world
   ```
4. Sigue con el último módulo del índice.

## 🧠 Cómo usar los quizzes

Cada pregunta tiene la respuesta escondida en un bloque desplegable:

<details>
<summary>👉 Haz clic aquí para ver la respuesta</summary>

Así se ven las respuestas. Intenta contestar **antes** de abrirlas.

</details>
