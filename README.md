# Entrega final — ETL con Airflow y PostgreSQL

## Alumno y repositorio

- **Nombre:** Pedro Ortiz
- **URL del repositorio:** https://github.com/POrtizDiaz/ortiz-pedro-contenedores

## Requisitos

He hecho el proyecto con estas versiones:

| Programa | Versión |
|---|---|
| Sistema operativo | Ubuntu 26.04.1 LTS |
| Docker | 29.10.0 |
| Docker Compose | 2.40.3 |
| Minikube | v1.39.0 |
| `kubectl` | v1.35.11 |

## Arrancar el proyecto

1. Copia `.env.example` a `.env` y utiliza una contraseña local de prueba.
2. Ejecuta `docker compose config -q`.
3. Ejecuta `docker compose up -d`.
4. Abre Airflow en [http://localhost:8082](http://localhost:8082).
5. Ejecuta el DAG `etl_productos`.

Primero creé mi archivo `.env` a partir del ejemplo, comprobé que el Compose no
tenía errores de formato y levanté los dos servicios: Airflow y PostgreSQL.

### El fallo de configuración

Al ejecutar el DAG, las tareas `extraer` y `transformar` terminaban bien, pero
`cargar` fallaba. En el log de la tarea aparecía esto:

```
connection to server at "localhost", port 5432 failed: Connection refused
```

El problema era que `ETL_DB_HOST` valía `localhost`. Dentro de un contenedor,
`localhost` es el propio contenedor, así que Airflow se buscaba a sí mismo en
lugar de conectarse a PostgreSQL.

Lo solucioné poniendo `postgres`, que es el nombre del servicio en Compose, en
`.env`, en `.env.example` y en el valor por defecto de `docker-compose.yml`.
Después ejecuté `docker compose up -d` para que el contenedor de Airflow cogiera
el nuevo valor (con `docker compose restart` no habría bastado) y volví a lanzar
el DAG, que esta vez terminó bien.

El detalle está en [FALLOS.md](FALLOS.md) y todos los comandos que he usado, en
[COMANDOS.md](COMANDOS.md).

## Comprobar la ETL

```bash
docker compose exec postgres psql -U airflow -d datos \
  -c "SELECT id, nombre, precio_con_iva FROM productos ORDER BY id;"
```

El DAG tiene tres tareas:

- `extraer`: lee los productos de `data/productos.csv`.
- `transformar`: quita los espacios sobrantes del nombre, lo pasa a mayúsculas y
  calcula el precio con el 21 % de IVA, redondeado a dos decimales.
- `cargar`: crea la tabla `productos` en la base de datos `datos`, si no existe,
  e inserta las filas.

El resultado son tres filas:

| id | nombre | precio_con_iva |
|---|---|---|
| 1 | TECLADO | 24.20 |
| 2 | RATON | 12.10 |
| 3 | PANTALLA | 121.00 |

Evidencias:

- [Las tres tareas en Success](evidencias/ok-tareas.png)
- [Consulta a la tabla productos](evidencias/ok-consulta-productos.png)

## Persistencia y limpieza

Detuve el proyecto con `docker compose down` y lo volví a arrancar con
`docker compose up -d`. Los contenedores y la red se eliminaron y se crearon de
nuevo, pero la tabla seguía teniendo las mismas tres filas sin volver a ejecutar
el DAG ([captura](evidencias/ok-persistencia.png)).

Esto pasa porque los datos se guardan en el volumen `postgres_data`, que no
depende de los contenedores.

- `docker compose down`: detiene el proyecto y conserva los datos.
- `docker compose down -v`: borra también el volumen y, con él, los datos.

El script de `postgres-init`, que crea la base de datos `datos`, solo se ejecuta
cuando el volumen está vacío.

## Imagen de Docker y Deployment local

En el `Dockerfile` añadí dos instrucciones `COPY` para meter el DAG y el CSV
dentro de la imagen. En Compose no hacía falta porque las carpetas se montan con
un bind mount, pero el Deployment no monta nada de mi ordenador.

Construí la imagen y comprobé que los dos archivos estaban dentro
([captura](evidencias/ok-imagen.png)):

```bash
docker build -t airflow-etl:1.0 .
docker run --rm airflow-etl:1.0 bash -c "ls /opt/airflow/dags /opt/airflow/data"
```

Después arranqué Minikube y le cargué la imagen. Este paso es necesario porque
Minikube tiene su propio almacén de imágenes y el Deployment usa
`imagePullPolicy: Never`, así que no intenta descargarla.

```bash
minikube start --driver=docker
minikube image load airflow-etl:1.0
kubectl apply -f k8s/airflow-deployment.yaml
kubectl get pods
```

Cuando el pod estaba en `1/1 Running`, abrí la interfaz con `port-forward`. Usé
el puerto 8083 porque el 8082 lo estaba usando Compose:

```bash
kubectl port-forward deployment/airflow-etl 8083:8080
```

En [http://localhost:8083](http://localhost:8083) aparecía el DAG con sus tres
tareas ([captura](evidencias/ok-k8s-dag-tareas.png)). Aquí no lo ejecuté, porque
la ETL solo se ejecuta en Compose.

Para terminar, cerré el túnel con `Ctrl+C`, retiré el Deployment y apagué
Minikube ([captura](evidencias/ok-k8s-limpieza.png)):

```bash
kubectl delete -f k8s/airflow-deployment.yaml
minikube stop
```

## Conclusiones

Lo que más me ha servido es entender que cada contenedor tiene su propio
`localhost` y que para hablar con otro servicio hay que usar su nombre. También
he aprendido a mirar el log de una tarea para buscar la causa de un fallo en
lugar de cambiar cosas al azar.

Otras cosas que me han quedado más claras:

- En los puertos, primero va el de mi ordenador y después el del contenedor.
- Las variables de entorno se fijan al crear el contenedor.
- El volumen es lo que conserva los datos, no el contenedor.
- Un bind mount enseña mis archivos al contenedor, mientras que `COPY` los
  guarda dentro de la imagen.

Como mejoras, evitaría que la ETL duplique las filas, porque ahora cada
ejecución las vuelve a insertar, y quitaría la contraseña por defecto que hay en
`docker-compose.yml`.
