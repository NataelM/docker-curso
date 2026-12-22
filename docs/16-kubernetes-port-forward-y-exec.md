# 16 · Kubernetes: `port-forward` y terminal interactiva en Pods

[⬅ Anterior: Kubernetes, tu primer Pod](15-kubernetes-primer-pod.md) · [Índice](../README.md)

---

## 🎯 Objetivo

Entrar a un Pod de dos formas:

- **`kubectl port-forward`**: abrir en tu navegador la web que sirve el Pod.
- **`kubectl exec -it`**: abrir una **terminal dentro** del contenedor del Pod.

Son el equivalente en Kubernetes de `-p` / `ports:` y de `docker exec -it`.

---

## 1. `kubectl port-forward`: llegar al Pod desde tu PC

El Pod `nginx-pod` tiene un nginx escuchando en su puerto **80**, pero ese puerto está **dentro del clúster**: desde tu navegador no se llega. `port-forward` abre un "túnel" desde un puerto de tu máquina hasta el puerto del Pod:

```bash
sudo kubectl port-forward nginx-pod 8090:80
```

```
Forwarding from 127.0.0.1:8090 -> 80
Forwarding from [::1]:8090 -> 80
Handling connection for 8090
```

| Parte | Qué significa |
|-------|---------------|
| `port-forward` | "Reenvía un puerto de mi máquina hacia un Pod" |
| `nginx-pod` | El Pod al que llegar (su nombre de `kubectl get pods`) |
| `8090:80` | **`TU_MÁQUINA:POD`**: el `8090` de tu máquina lleva al `80` del Pod |

Mientras está corriendo, abre **`http://localhost:8090`** y verás *Welcome to nginx!*. Cada vez que entras, la terminal escribe `Handling connection for 8090`.

> 💡 **Mismo orden que en Docker:** `8090:80` se lee igual que `-p 8090:80` o `ports: - "8090:80"`: **izquierda = tu máquina, derecha = el contenedor/Pod**.

### Cómo se comporta (lo comprobé)

| Situación | Resultado |
|-----------|-----------|
| Mientras `port-forward` está corriendo | `http://localhost:8090` → *Welcome to nginx!* ✅ |
| Desde otro equipo, con `http://192.168.3.200:8090` | ❌ No conecta: solo escucha en `localhost` (`127.0.0.1`), es decir, **en la propia Pi** |
| Después de cortarlo (`Ctrl + C`) | ❌ Ya no conecta: el túnel se cierra |

### `port-forward` vs `ports:` de Docker Compose

| | `ports:` (Docker / Compose) | `kubectl port-forward` |
|---|---|---|
| ¿Dónde se escribe? | En el `docker run -p` o en el `docker-compose.yml` | Es un comando aparte, no va en el manifiesto |
| ¿Cuánto dura? | Mientras exista el contenedor | **Mientras el comando esté abierto** |
| ¿Ocupa la terminal? | No | **Sí**: se queda esperando hasta `Ctrl + C` |
| ¿Desde dónde se entra? | Desde tu red (`0.0.0.0`) | Solo desde la propia máquina (`localhost`) |

> 💡 **Analogía:** `ports:` es una **puerta** fija en la pared. `port-forward` es **sujetar la puerta abierta con la mano**: funciona mientras la sujetas; cuando sueltas (`Ctrl + C`), se cierra.

---

## 2. `kubectl exec -it`: terminal interactiva en un Pod

```bash
sudo kubectl exec -it nginx-pod -- bash
```

```
root@nginx-pod:/#
```

Ahora estás **dentro** del contenedor del Pod, igual que con `docker exec -it` en el [módulo 03](03-interactuar-con-contenedores.md). Para salir: **`exit`**.

| Parte | Qué significa | En Docker |
|-------|---------------|-----------|
| `exec` | Ejecutar un comando dentro del contenedor de un Pod | `docker exec` |
| `-i` | Interactivo: mantiene abierta la entrada para que puedas escribir | `-i` |
| `-t` | Le da una terminal (TTY) | `-t` |
| `nginx-pod` | El **Pod** en el que entrar | El nombre del contenedor |
| `--` | Separa las opciones de `kubectl` del comando que se ejecuta dentro | (no hace falta) |
| `bash` | El comando a ejecutar dentro: una terminal bash | `bash` |

### El `--` es obligatorio

Todo lo que va **después** de `--` es el comando que se ejecuta **dentro** del contenedor. Sin `--`, `kubectl` da error:

```
error: exec [POD] [COMMAND] is not supported anymore. Use exec [POD] -- [COMMAND] instead
```

### Ejecutar un solo comando (sin `-it`)

Igual que en Docker, si solo quieres **un** comando y ver su resultado, no hace falta `-it` ni abrir `bash`:

```bash
sudo kubectl exec nginx-pod -- hostname
# nginx-pod

sudo kubectl exec nginx-pod -- ls /usr/share/nginx/html
# 50x.html  index.html        ← la web que ves con port-forward
```

### Dentro del Pod

| Comando dentro | Qué ves |
|----------------|---------|
| `hostname` | `nginx-pod`: el nombre del **Pod** |
| `cat /etc/os-release` | `Debian GNU/Linux 13 (trixie)`: el sistema de la imagen `nginx` |
| `ls /usr/share/nginx/html` | `index.html`, la página *Welcome to nginx!* |
| `exit` | Sales y vuelves a la terminal de tu Pi |

---

## ⚠️ Errores comunes

| Error / síntoma | Causa | Solución |
|-----------------|-------|----------|
| `exec [POD] [COMMAND] is not supported anymore` | Falta el `--` antes del comando | `kubectl exec -it nginx-pod -- bash` |
| `Error from server (NotFound): pods "X" not found` | El nombre del Pod está mal | Míralo con `sudo kubectl get pods` |
| `http://localhost:8090` no carga | El `port-forward` no está corriendo (o lo cortaste) | Vuelve a lanzarlo y déjalo abierto |
| No carga desde otro equipo con la IP de la Pi | `port-forward` solo escucha en `localhost` | Ábrelo desde la propia Pi |

---

## ✅ Resumen

```bash
sudo kubectl port-forward nginx-pod 8090:80   # http://localhost:8090 → puerto 80 del Pod (Ctrl+C para cerrar)
sudo kubectl exec -it nginx-pod -- bash       # terminal dentro del Pod (exit para salir)
sudo kubectl exec nginx-pod -- hostname       # un solo comando, sin -it
```

- **`port-forward MÁQUINA:POD`** abre un túnel temporal: funciona **solo mientras el comando está abierto** y solo desde `localhost`.
- **`exec -it POD -- bash`** = `docker exec -it CONTENEDOR bash`, pero con el nombre del **Pod** y el **`--`** obligatorio.
- Lo que va después de `--` se ejecuta **dentro** del contenedor.
