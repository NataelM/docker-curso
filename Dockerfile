# directiva para settear la imagen que
# quiero cargar [nombre_imagen]:[version]
# si no se pone versin se asigna la ultima
FROM ubuntu:18.04 

# variables de entorno
# las variables de entorno por convención van en mayúsculas
ENV DEBIAN_FRONTEND=noninteractive
ENV VERSION=1.0.0

# una especie de varibale de entorno que se 
# puede pasar al momento de construir la imagen
# son como variables en un lenguaje de programación, 
# se pueden usar en cualquier parte del Dockerfile
ARG TEXT_EDITOR=nano

# directiva para ejecutar comandos dentro
# del contendor (lista de instrucciones) 
# la "\"" es para dar in salto de linea
# las varibles de entorno se se mandan a llamar con "$"
RUN apt-get update && apt-get install -y \ 
    python3 \
    curl \
    nginx

# esta directiva permite copiar archivos desde 
# el host al contenedor
# todo lo de la carpeta actual "." del host lo copia 
# a /app del contenedor
COPY . /app 

# definir un entorno de trabajo, lo que va después 
# de esta directiva se ejecuta dentro de /app
# y cuando se ejecute el contenedor, 
# nos colocará dentro de /app
WORKDIR /app

# directiva para ejecutar un comando al momento de
# iniciar el contenedor
# CMD ["nginx", "-g", "daemon off;"]

# directiva para ejecutar un comando al momento de
# iniciar el contenedor
# la diferencia con CMD es que ENTRYPOINT 
# no se puede sobreescribir
ENTRYPOINT ["nginx", "-g", "daemon off;"]