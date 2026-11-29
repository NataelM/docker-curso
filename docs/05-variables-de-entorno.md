# 05 · Variables de entorno

[⬅ Anterior: Puertos, logs e inspect](04-puertos-logs-inspect.md) · [Índice](../README.md) · [Siguiente: Volúmenes ➡](06-volumenes.md)

---

## 🎯 Objetivo

Configurar un contenedor **al crearlo** sin modificar la imagen, usando variables de entorno.

---

## 1. ¿Qué es una variable de entorno?

Es un par **`NOMBRE=valor`** que se le pasa a un programa para configurarlo. Muchas imágenes oficiales leen variables de entorno al arrancar para saber, por ejemplo, qué contraseña usar o qué base de datos crear.

> 💡 Son como los "ajustes iniciales" de la aplicación. La imagen es la misma para todos; cada uno la configura con sus variables.

---

## 2. Sintaxis: el flag `-e`

```bash
docker run -e NOMBRE=valor IMAGEN
```

Puedes repetir `-e` tantas veces como necesites:

```bash
docker run -e VAR1=hola -e VAR2=mundo IMAGEN
```

---

## 3. Ejemplo completo: MySQL

```bash
docker run -d \
  -p 3309:3306 \
  --name mi-mysql \
  -e MYSQL_ROOT_PASSWORD=contraseña \
  -e MYSQL_DATABASE=test \
  mysql
```

| Parte | Qué hace |
|-------|----------|
| `-d` | En segundo plano |
| `-p 3309:3306` | MySQL escucha en el **3306** dentro del contenedor; desde tu PC te conectas al **3309** |
| `--name mi-mysql` | Nombre del contenedor |
| `-e MYSQL_ROOT_PASSWORD=contraseña` | Contraseña del usuario `root` de MySQL (**obligatoria** en esta imagen) |
| `-e MYSQL_DATABASE=test` | Crea automáticamente una base de datos llamada `test` |
| `mysql` | Imagen oficial de MySQL |

> ⚠️ **Ojo con las mayúsculas:** los nombres de las variables **distinguen mayúsculas y minúsculas**. La imagen de MySQL espera `MYSQL_ROOT_PASSWORD`; si escribes `mysql_root_password` la ignora y el contenedor se detiene con un error.

> 💡 ¿Cómo sé qué variables acepta una imagen? En su página de **Docker Hub** (por ejemplo, busca "mysql" en hub.docker.com), sección *Environment Variables*.

> 💡 La `\` al final de cada línea solo sirve para partir un comando largo en varias líneas. También puedes escribirlo todo en una sola línea.

### Comprobar que funcionó

```bash
docker logs mi-mysql          # espera a ver "ready for connections"
docker exec -it mi-mysql mysql -u root -p
# Escribe la contraseña y luego:
# mysql> SHOW DATABASES;      ← debe aparecer "test"
# mysql> exit
```

### Ver las variables de un contenedor

```bash
docker exec mi-mysql env                               # dentro del contenedor
docker inspect --format '{{.Config.Env}}' mi-mysql     # desde fuera
```

---

## 🔐 Buenas prácticas

- No subas contraseñas reales a GitHub ni las dejes en comandos que compartas.
- Para muchas variables puedes usar un archivo: `docker run --env-file mis-variables.env ...` (y añadir ese archivo a `.gitignore`).

---

## ✅ Resumen

- `-e NOMBRE=valor` configura el contenedor al crearlo.
- Cada imagen documenta qué variables acepta (Docker Hub).
- Los nombres **distinguen mayúsculas**.

📝 **[Haz el quiz de este módulo](../quizzes/quiz-05-variables-entorno.md)**
