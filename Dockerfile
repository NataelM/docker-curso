# directiva para settear la imagen que
# quiero cargar [nombre_imagen]:[version]
# si no se pone versin se asigna la ultima
FROM ubuntu:18.04 

# directiva para ejecutar comandos dentro
# del contendor (lista de instrucciones) 
# la "\"" es para dar in salto de linea
RUN apt-get update && apt-get install -y \ 
    python3 \
    curl \
    nano 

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