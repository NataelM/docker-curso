# 15 · Kubernetes

[⬅ Anterior: Docker Compose con build](14-compose-con-build.md) · [Índice](../README.md)

---

## 🎯 Objetivo

Primeros pasos en **Kubernetes** con k3s en tu Raspberry Pi: ver el **nodo**, crear un **Pod** con un archivo YAML, ver sus detalles, entrar en él y borrarlo.

Comandos de este tema:

```bash
sudo kubectl get nodes                        # ver los nodos
sudo kubectl apply -f nginx-pod.yml           # crear el Pod del archivo
sudo kubectl get pods                         # ver los Pods
sudo kubectl describe pods/nginx-pod          # detalles y eventos de un Pod
sudo kubectl port-forward nginx-pod 8090:80   # abrir el Pod en http://localhost:8090
sudo kubectl exec -it nginx-pod -- bash       # terminal dentro del Pod
sudo kubectl delete pod nginx-pod-1           # borrar un Pod por nombre
sudo kubectl delete -f nginx-pod.yml          # borrar lo que dice el archivo
```

---

## 1. Dockerfile vs Docker Compose vs Kubernetes

Antes de empezar, las tres herramientas del curso comparadas en los pilares que hemos visto:

| Pilar | `Dockerfile` | Docker Compose | Kubernetes |
|-------|--------------|----------------|------------|
| **¿Qué es?** | La receta para fabricar **una imagen** | Un archivo que define **un conjunto de servicios** (contenedores) que trabajan juntos | Un sistema que **organiza y vigila** contenedores en un **clúster** de máquinas |
| **Archivo** | `Dockerfile`, `Dockerfile.python`, `Dockerfile.node` | `docker-compose.yml` | Manifiesto YAML: `nginx-pod.yml` |
| **Formato** | Instrucciones: `FROM`, `RUN`, `COPY`, `WORKDIR`, `ENTRYPOINT`... | YAML: `services:`, `image:`, `ports:`, `volumes:`... | YAML: `apiVersion`, `kind`, `metadata`, `spec` |
| **¿Qué crea?** | **Una imagen** | **Contenedores** (+ red y volúmenes) | **Pods** (con contenedores dentro) |
| **Unidad** | Imagen | Servicio → contenedor | Pod |
| **Comando para crear** | `docker build -t nombre .` | `docker compose up -d` | `kubectl apply -f nginx-pod.yml` |
| **Comando para ver** | `docker images` | `docker compose ps` | `kubectl get pods` |
| **Ver detalles** | `docker image inspect` | `docker inspect` / `docker compose logs` | `kubectl describe pods/nombre` |
| **Borrar** | `docker rmi` | `docker compose down` | `kubectl delete pod nombre` o `kubectl delete -f archivo.yml` |
| **La imagen...** | La **fabrica** | La **usa** (`image:`) o la **construye** (`build:`) | La **usa** (`image:`) |
| **Abrir un puerto** | — (se hace al ejecutar) | `ports: - "8080:80"` | `kubectl port-forward` ([sección 9](#9-llegar-al-pod-desde-tu-pc-kubectl-port-forward)) |
| **Terminal interactiva** | — | `docker compose exec servicio bash` | `kubectl exec -it pod -- bash` ([sección 10](#10-terminal-interactiva-kubectl-exec--it)) |
| **¿Dónde corre?** | — (solo fabrica) | En **una** máquina | En **uno o varios nodos** |
| **¿Quién ejecuta los contenedores?** | — | Docker | En tu Pi, **containerd** (k3s) |
| **Comando base** | `docker` | `docker compose` | `kubectl` |

```
 Dockerfile ──docker build──► IMAGEN ─┬─► docker-compose.yml ──up──────► contenedores (una máquina)
 (receta)                             │   (conjunto de servicios)
                                      └─► manifiesto de Kubernetes ──apply──► Pods (clúster)
```

> 💡 **En una frase:** el **Dockerfile** fabrica la imagen; **Compose** levanta varios contenedores juntos en una máquina; **Kubernetes** crea y vigila Pods en un clúster. Kubernetes **no fabrica** imágenes: usa las que ya existen.

---

## 2. ¿Qué es Kubernetes?

**Kubernetes** (abreviado **K8s**) es un sistema que **organiza y vigila contenedores**. Tú le dices *qué* quieres que esté corriendo, y Kubernetes se encarga de crearlo y mantenerlo.

> 💡 **Analogía:** Docker es el **cocinero** que prepara cada plato (contenedor). Kubernetes es el **jefe de cocina**: decide en qué fogón va cada plato y vigila que no falte ninguno.

En tu Raspberry Pi está instalado **k3s**, una versión ligera de Kubernetes. Su comando `kubectl` es el que usas para hablar con el clúster.

---

## 3. Los conceptos: nodo y Pod

| Concepto | Qué es | En tu caso |
|----------|--------|------------|
| **Clúster** | El conjunto de máquinas que maneja Kubernetes | Solo tu Raspberry Pi |
| **Nodo** (*node*) | Cada máquina del clúster | `rpi5` |
| **Pod** | La unidad más pequeña que crea Kubernetes: **un "envoltorio" con uno o varios contenedores** | `nginx-pod-1` |
| **Contenedor** | Lo mismo que en Docker: un programa aislado, creado desde una imagen | `nginx-pod`, con la imagen `nginx` |

```
 Clúster
 └── Nodo rpi5  (tu Raspberry Pi)
     └── Pod nginx-pod-1
         └── Contenedor nginx-pod  (imagen nginx)
```

> 💡 En Docker creas **contenedores** directamente. En Kubernetes creas **Pods**, y el Pod lleva dentro los contenedores.

---

## 4. Ver los nodos: `kubectl get nodes`

```bash
sudo kubectl get nodes
```

```
NAME   STATUS   ROLES           AGE    VERSION
rpi5   Ready    control-plane   111d   v1.36.4+k3s1
```

| Columna | Qué significa |
|---------|---------------|
| `NAME` | Nombre del nodo (tu Raspberry Pi) |
| `STATUS` | `Ready` = el nodo está listo para ejecutar Pods |
| `ROLES` | `control-plane` = es el nodo que **dirige** el clúster (como solo hay uno, también ejecuta los Pods) |
| `AGE` | Hace cuánto se unió al clúster |
| `VERSION` | Versión de Kubernetes (aquí, de k3s) |

> 💡 **¿Por qué `sudo`?** `kubectl` necesita leer el archivo de configuración de k3s (`/etc/rancher/k3s/k3s.yaml`), y ese archivo solo lo puede leer `root`. Sin `sudo` sale: `error loading config file "/etc/rancher/k3s/k3s.yaml": open /etc/rancher/k3s/k3s.yaml: permission denied`.

---

## 5. Tu primer Pod: `nginx-pod.yml`

```yaml
# apiVersion: v1, está especificando la versión de la API de Kubernetes
# que se está utilizando para definir el recurso.
# En este caso, se está utilizando la versión "v1" de la API.
apiVersion: v1
# directiva kind: define el tipo de recurso que se está creando(utilizando)
kind: Pod
# metadata: define la información de metadatos del pod,
# como su nombre y etiquetas.
metadata:
  # name: especifica el nombre del pod
  name: nginx-pod-1
# spec: define la especificación del pod, que incluye detalles sobre
# los contenedores que se ejecutarán dentro del pod.
spec:
  # containers: define la lista de contenedores que se ejecutarán
  # dentro del pod.
  containers:
    # name: especifica el nombre del contenedor
    - name: nginx-pod
    # image: especifica la imagen del contenedor
      image: nginx
```

Este tipo de archivo se llama **manifiesto**: describe **qué quieres** que exista en el clúster.

### Línea por línea

| Línea | Qué significa | Parecido en `docker-compose.yml` |
|-------|---------------|----------------------------------|
| `apiVersion: v1` | Versión de la API de Kubernetes para este tipo de recurso | — |
| `kind: Pod` | Qué tipo de recurso crear: un **Pod** | — |
| `metadata:` → `name: nginx-pod-1` | Nombre del **Pod** | El nombre del servicio |
| `spec:` | La descripción del Pod: qué lleva dentro | — |
| `containers:` | Lista de contenedores del Pod (cada uno empieza con `-`) | `services:` |
| `- name: nginx-pod` | Nombre del **contenedor** dentro del Pod | `container_name:` |
| `image: nginx` | Imagen del contenedor | `image: nginx` |

> 💡 Hay **dos nombres**: el del Pod (`nginx-pod-1`, en `metadata`) y el del contenedor (`nginx-pod`, en `containers`). `kubectl get pods` muestra el del Pod.

---

## 6. Crear el Pod: `kubectl apply -f`

```bash
sudo kubectl apply -f nginx-pod.yml
```

| Parte | Qué significa |
|-------|---------------|
| `apply` | "Haz que el clúster quede **como dice el archivo**" |
| `-f nginx-pod.yml` | El archivo (*file*) con el manifiesto |

Lo que responde:

| Situación | Respuesta |
|-----------|-----------|
| El Pod no existía | `pod/nginx-pod-1 created` |
| Ya existe y el archivo no cambió | `pod/nginx-pod-1 unchanged` |

> 💡 `apply` se parece a `docker compose up -d`: lees un archivo y Kubernetes crea lo que describe.

---

## 7. Ver los Pods: `kubectl get pods`

```bash
sudo kubectl get pods
```

```
NAME          READY   STATUS    RESTARTS      AGE
nginx-pod     1/1     Running   11 (9d ago)   92d
nginx-pod-1   1/1     Running   0             2m27s
```

| Columna | Qué significa |
|---------|---------------|
| `NAME` | Nombre del Pod (el de `metadata.name`) |
| `READY` | Contenedores listos / contenedores del Pod. `1/1` = su único contenedor está listo |
| `STATUS` | `Running` = el Pod está corriendo |
| `RESTARTS` | Cuántas veces se ha reiniciado el contenedor |
| `AGE` | Hace cuánto se creó el Pod |

Aparecen **dos Pods** porque Kubernetes los identifica **por su nombre**:

- `nginx-pod`: un Pod anterior, creado hace 92 días (el 20 de septiembre) con el nombre `nginx-pod`.
- `nginx-pod-1`: el que acabas de crear con `apply`.

`apply` creó uno nuevo porque el nombre `nginx-pod-1` no existía; el anterior sigue existiendo.

### ¿Y el contenedor? No sale en `docker ps`

k3s **no usa Docker** para ejecutar los contenedores, sino **containerd**, otro programa que también ejecuta contenedores. Por eso el contenedor `nginx-pod` **no aparece** en `docker ps`, y k3s descargó la imagen `nginx` por su cuenta aunque Docker ya la tuviera.

---

## 8. Ver los detalles y eventos de un Pod: `kubectl describe`

`kubectl get pods` da un resumen de una línea. **`kubectl describe`** da la **ficha completa** del Pod, con sus **eventos**: lo que le ha ido pasando, como un registro (*log*) de su vida.

### La ayuda: `--help`

```bash
sudo kubectl describe --help
```

Explica el comando y trae ejemplos. Los que nos sirven:

```
  # Describe a pod
  kubectl describe pods/nginx

  # Describe all pods
  kubectl describe pods
```

> 💡 `--help` funciona con cualquier comando de `kubectl`: `kubectl get --help`, `kubectl delete --help`...

### Describir tu Pod

```bash
sudo kubectl describe pods/nginx-pod
```

`pods/nginx-pod` se lee "el recurso de tipo **pods** llamado **nginx-pod**". También vale con espacio: `kubectl describe pod nginx-pod`.

Lo más útil de la salida:

```
Name:             nginx-pod
Namespace:        default
Node:             rpi5/192.168.3.200
Start Time:       Sun, 20 Sep 2026 19:17:33 -0600
Status:           Running
IP:               10.42.0.85
Containers:
  nginx-pod:
    Image:          nginx
    State:          Running
      Started:      Fri, 11 Dec 2026 21:25:53 -0600
    Last State:     Terminated
      Exit Code:    255
    Ready:          True
    Restart Count:  11
...
Events:           <none>
```

| Campo | Qué significa |
|-------|---------------|
| `Name` | Nombre del Pod |
| `Node` | En qué nodo corre (`rpi5`) y su IP |
| `Start Time` | Cuándo se creó el Pod |
| `Status` | Estado del Pod (`Running`) |
| `IP` | IP del Pod **dentro del clúster** (por eso hace falta `port-forward` para llegar desde tu PC) |
| `Containers:` | Los contenedores del Pod, con su nombre (`nginx-pod`) e imagen (`nginx`) |
| `State` | Estado actual del contenedor y desde cuándo |
| `Last State` | Cómo terminó **la vez anterior**, antes de reiniciarse |
| `Restart Count` | Veces que se ha reiniciado (la columna `RESTARTS` de `get pods`) |
| `Events` | Lo que le ha pasado al Pod últimamente |

### Los eventos

Con un Pod recién creado, `Events` muestra sus pasos. Así salió `nginx-pod-1` justo después del `apply`:

```
Events:
  Normal  Scheduled  ...  Successfully assigned default/nginx-pod-1 to rpi5
  Normal  Pulling    ...  Pulling image "nginx"
  Normal  Pulled     ...  Successfully pulled image "nginx" in 6.844s
  Normal  Created    ...  Container created
  Normal  Started    ...  Container started
```

| Evento | Qué pasó |
|--------|----------|
| `Scheduled` | Kubernetes eligió en qué nodo ponerlo (`rpi5`) |
| `Pulling` / `Pulled` | Descargó la imagen `nginx` |
| `Created` / `Started` | Creó y arrancó el contenedor |

En `nginx-pod` sale `Events: <none>` porque los eventos **solo se guardan un tiempo** (alrededor de una hora): es un Pod antiguo sin novedades recientes.

---

## 9. Llegar al Pod desde tu PC: `kubectl port-forward`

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

## 10. Terminal interactiva: `kubectl exec -it`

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

## 11. Eliminar Pods: `kubectl delete`

Hay **dos formas** de borrar un Pod.

### Por su nombre

```bash
sudo kubectl delete pod nginx-pod-1
```

```
pod "nginx-pod-1" deleted from default namespace
```

| Parte | Qué significa |
|-------|---------------|
| `delete` | Borrar |
| `pod` | El tipo de recurso |
| `nginx-pod-1` | El nombre del Pod (el de `kubectl get pods`) |

### Por el archivo de configuración (`-f`)

```bash
sudo kubectl delete -f nginx-pod.yml
```

Borra lo que **describe el archivo**: Kubernetes lee el `kind` (`Pod`) y el `metadata.name` (`nginx-pod-1`) y borra ese Pod. Es el camino inverso de `apply -f`:

| Comando | Qué hace con lo que dice `nginx-pod.yml` |
|---------|-------------------------------------------|
| `sudo kubectl apply -f nginx-pod.yml` | Lo **crea** |
| `sudo kubectl delete -f nginx-pod.yml` | Lo **borra** |

> 💡 Como usa el nombre que hay **dentro** del archivo, `delete -f nginx-pod.yml` borra `nginx-pod-1` (el de `metadata.name`), **no** el Pod `nginx-pod`, aunque el archivo se llame parecido.

### Comprobarlo

```bash
sudo kubectl get pods
```

```
NAME        READY   STATUS    RESTARTS      AGE
nginx-pod   1/1     Running   11 (9d ago)   92d
```

`nginx-pod-1` ya no aparece. Si intentas borrarlo otra vez:

```
Error from server (NotFound): pods "nginx-pod-1" not found
```

> 💡 Comparado con Docker: `kubectl delete pod` es como `docker rm -f`, y `kubectl delete -f archivo.yml` es como `docker compose down` (borra lo que dice el archivo).

---

## ⚠️ Errores comunes

| Error / síntoma | Causa | Solución |
|-----------------|-------|----------|
| `error loading config file "/etc/rancher/k3s/k3s.yaml": ... permission denied` | `kubectl` sin `sudo` en k3s | `sudo kubectl ...` |
| `Error from server (NotFound): pods "X" not found` | El Pod no existe (nombre mal escrito o ya borrado) | Míralo con `sudo kubectl get pods` |
| `error when deleting "nginx-pod.yml": pods "nginx-pod-1" not found` | El Pod del archivo ya estaba borrado | Nada que hacer: ya no existe |
| `exec [POD] [COMMAND] is not supported anymore` | Falta el `--` antes del comando | `kubectl exec -it nginx-pod -- bash` |
| `http://localhost:8090` no carga | El `port-forward` no está corriendo (o lo cortaste) | Vuelve a lanzarlo y déjalo abierto |
| No carga desde otro equipo con la IP de la Pi | `port-forward` solo escucha en `localhost` | Ábrelo desde la propia Pi |
| `Events: <none>` en `describe` | Los eventos se borran tras un tiempo | Normal en Pods antiguos |

---

## ✅ Resumen

```yaml
apiVersion: v1
kind: Pod                 # tipo de recurso
metadata:
  name: nginx-pod-1       # nombre del Pod
spec:
  containers:
    - name: nginx-pod     # nombre del contenedor
      image: nginx        # imagen
```

```bash
sudo kubectl get nodes                        # máquinas del clúster (rpi5, Ready)
sudo kubectl apply -f nginx-pod.yml           # crear lo que dice el archivo
sudo kubectl get pods                         # Pods y su estado (Running)
sudo kubectl describe pods/nginx-pod          # ficha completa + eventos (--help para ver ejemplos)
sudo kubectl port-forward nginx-pod 8090:80   # túnel temporal → http://localhost:8090 (Ctrl+C para cerrar)
sudo kubectl exec -it nginx-pod -- bash       # terminal dentro del Pod (exit para salir)
sudo kubectl delete pod nginx-pod-1           # borrar por nombre
sudo kubectl delete -f nginx-pod.yml          # borrar lo que dice el archivo
```

- **Dockerfile** fabrica una imagen; **Docker Compose** levanta un conjunto de servicios; **Kubernetes** crea y vigila Pods en un clúster.
- **Nodo** = una máquina del clúster. **Pod** = la unidad mínima de Kubernetes, con uno o varios contenedores dentro.
- El **manifiesto** YAML describe qué quieres: `apply -f` lo crea y `delete -f` lo borra.
- Kubernetes identifica los Pods **por su nombre** (`metadata.name`).
- **`describe`** muestra la ficha del Pod y sus **eventos** recientes.
- **`port-forward MÁQUINA:POD`** funciona solo mientras el comando está abierto y desde `localhost`.
- **`exec -it POD -- bash`**: lo que va después de `--` se ejecuta dentro del contenedor.
- k3s usa **containerd**, no Docker: sus contenedores no salen en `docker ps`.
