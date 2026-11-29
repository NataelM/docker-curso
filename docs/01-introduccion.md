# 01 · Introducción a Docker

[⬅ Índice](../README.md) · [Siguiente: Comandos básicos ➡](02-comandos-basicos.md)

---

## 🎯 Objetivo

Entender **qué es Docker**, para qué sirve y en qué se diferencia de una máquina virtual.

---

## 1. El problema que resuelve Docker

Seguro has oído esto alguna vez:

> "Pues en mi computadora sí funciona" 🤷

Una aplicación necesita muchas cosas para funcionar: un sistema operativo, librerías, versiones concretas de Python, Node o Java, configuraciones... Si en otra computadora falta algo o la versión es distinta, la aplicación falla.

**Docker empaqueta la aplicación junto con todo lo que necesita** en una "caja" que funciona igual en cualquier computadora que tenga Docker.

---

## 2. Conceptos clave

| Concepto | Qué es | Analogía |
|----------|--------|----------|
| **Imagen** | Plantilla de **solo lectura** con el sistema y la app ya instalados | La **receta** o el **molde** de un pastel |
| **Contenedor** | Una imagen **en ejecución**. Puedes tener muchos contenedores de la misma imagen | El **pastel** hecho con ese molde |
| **Docker Hub** | Repositorio público de imágenes (`ubuntu`, `nginx`, `mysql`...) | Una "tienda de apps" de imágenes |
| **Docker Engine** | El programa que crea y ejecuta los contenedores | La cocina |

> 💡 **Regla de oro:** de **una imagen** se pueden crear **muchos contenedores**.

---

## 3. Máquina virtual vs contenedor

```
        MÁQUINA VIRTUAL                         CONTENEDORES
┌─────────┐ ┌─────────┐ ┌─────────┐   ┌─────────┐ ┌─────────┐ ┌─────────┐
│  App A  │ │  App B  │ │  App C  │   │  App A  │ │  App B  │ │  App C  │
├─────────┤ ├─────────┤ ├─────────┤   ├─────────┤ ├─────────┤ ├─────────┤
│ Libs    │ │ Libs    │ │ Libs    │   │ Libs    │ │ Libs    │ │ Libs    │
├─────────┤ ├─────────┤ ├─────────┤   └─────────┘ └─────────┘ └─────────┘
│ SO      │ │ SO      │ │ SO      │   ┌─────────────────────────────────┐
│ completo│ │ completo│ │ completo│   │          Docker Engine          │
└─────────┘ └─────────┘ └─────────┘   ├─────────────────────────────────┤
┌─────────────────────────────────┐   │   Sistema operativo (anfitrión) │
│   Hipervisor (VirtualBox, etc.) │   ├─────────────────────────────────┤
├─────────────────────────────────┤   │            Hardware             │
│   Sistema operativo (anfitrión) │   └─────────────────────────────────┘
├─────────────────────────────────┤
│            Hardware             │
└─────────────────────────────────┘
```

| Característica | Máquina virtual | Contenedor |
|----------------|-----------------|------------|
| Sistema operativo | Cada VM lleva **su propio SO completo** | **Comparten el kernel** del SO anfitrión |
| Tamaño | Gigabytes | Megabytes |
| Tiempo de arranque | Minutos | Segundos (o menos) |
| Consumo de recursos | Alto (RAM y CPU reservadas) | Bajo |
| Aislamiento | Muy fuerte | Fuerte, pero menor que una VM |
| Caso típico | Ejecutar otro SO completo (p. ej. Windows dentro de Linux) | Empaquetar y desplegar aplicaciones |

> 💡 **En resumen:** una VM **virtualiza el hardware**; un contenedor **virtualiza el sistema operativo**.

---

## 4. Comprobar la instalación

```bash
docker --version        # muestra la versión instalada
docker run hello-world  # descarga una imagen de prueba y la ejecuta
```

Si ves el mensaje `Hello from Docker!`, todo funciona. ✅

---

## ✅ Resumen

- Docker empaqueta una app con todas sus dependencias.
- **Imagen** = plantilla. **Contenedor** = imagen en ejecución.
- Los contenedores son más ligeros y rápidos que las VMs porque comparten el kernel del anfitrión.

📝 **[Haz el quiz de este módulo](../quizzes/quiz-01-introduccion.md)**
