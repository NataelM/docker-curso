# 15 · Kubernetes: tu primer Pod

[⬅ Anterior: Docker Compose con build](14-compose-con-build.md) · [Índice](../README.md) · [Siguiente: port-forward y terminal interactiva ➡](16-kubernetes-port-forward-y-exec.md)

---

## 🎯 Objetivo

Dar el primer paso en **Kubernetes**: ver el **nodo** de tu clúster, crear tu primer **Pod** con un archivo YAML y comprobar que está corriendo.

Comandos de esta lección:

```bash
sudo kubectl get nodes
sudo kubectl apply -f nginx-pod.yml
sudo kubectl get pods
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
| **La imagen...** | La **fabrica** | La **usa** (`image:`) o la **construye** (`build:`) | La **usa** (`image:`) |
| **Abrir un puerto** | — (se hace al ejecutar) | `ports: - "8080:80"` | `kubectl port-forward` ([módulo 16](16-kubernetes-port-forward-y-exec.md)) |
| **Terminal interactiva** | — | `docker compose exec servicio bash` | `kubectl exec -it pod -- bash` ([módulo 16](16-kubernetes-port-forward-y-exec.md)) |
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

Para ver lo que pasó con el Pod (descarga de la imagen, creación, arranque):

```bash
sudo kubectl describe pod nginx-pod-1
```

```
Events:
  Normal  Scheduled  ...  Successfully assigned default/nginx-pod-1 to rpi5
  Normal  Pulling    ...  Pulling image "nginx"
  Normal  Pulled     ...  Successfully pulled image "nginx" in 6.844s
  Normal  Created    ...  Container created
  Normal  Started    ...  Container started
```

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
sudo kubectl get nodes               # máquinas del clúster (rpi5, Ready)
sudo kubectl apply -f nginx-pod.yml  # crear (o actualizar) lo que dice el archivo
sudo kubectl get pods                # Pods y su estado (Running)
sudo kubectl describe pod NOMBRE     # detalle y eventos de un Pod
```

- **Kubernetes** organiza y vigila contenedores; en tu Pi está instalado como **k3s**.
- **Nodo** = una máquina del clúster. **Pod** = la unidad mínima de Kubernetes, con uno o varios contenedores dentro.
- El **manifiesto** YAML describe qué quieres; `kubectl apply -f` lo crea.
- Kubernetes identifica los Pods **por su nombre**: con otro nombre, `apply` crea un Pod nuevo.
- k3s usa **containerd**, no Docker: sus contenedores no salen en `docker ps`.
