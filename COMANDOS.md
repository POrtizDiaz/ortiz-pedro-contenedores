# Comandos y resultados

| Fase | Comando o acción | Qué quería comprobar | Resultado observado |
|---|---|---|---|
| Preparación | Copiar `.env.example` a `.env` y poner una contraseña de prueba | Tener la configuración local sin subir contraseñas a Git | Archivo `.env` creado |
| Validación | `docker compose config -q` | Que el archivo de Compose no tiene errores de formato | No muestra nada, así que no ha detectado errores |
| Arranque | `docker compose up -d` | Que los servicios arrancan en segundo plano | Se arrancan los contenedores de Airflow y PostgreSQL; PostgreSQL queda como healthy |
| Ejecución | Ejecutar el DAG `etl_productos` desde Airflow | Que la ETL funciona de principio a fin | `extraer` y `transformar` terminan bien, `cargar` falla |
| Corrección | `docker compose up -d` | Aplicar el cambio de `ETL_DB_HOST` | PostgreSQL healthy y Airflow arrancado |
| Ejecución | Volver a ejecutar el DAG | Que el fallo está resuelto | Las tres tareas terminan en Success |
| Comprobación | `docker compose exec -it postgres psql -U airflow datos -c "SELECT * FROM productos;"` | Que los datos están cargados y transformados | 3 filas: TECLADO 24.20, RATON 12.10 y PANTALLA 121.00 ([captura](evidencias/ok-consulta-productos.png)) |
| Persistencia | `docker compose down` | Detener el proyecto sin borrar los datos | Se eliminan los dos contenedores y la red |
| Persistencia | `docker compose up -d` | Volver a arrancar el proyecto | Se crea la red y arrancan los dos contenedores |
| Persistencia | Repetir la consulta a `productos` sin ejecutar el DAG | Que los datos se han conservado | Siguen las mismas 3 filas ([captura](evidencias/ok-persistencia.png)) |
| Imagen | `docker build -t airflow-etl:1.0 .` | Construir una imagen con el DAG y el CSV dentro | Se crea la imagen `airflow-etl:1.0` |
| Imagen | `docker run --rm airflow-etl:1.0 bash -c "ls /opt/airflow/dags /opt/airflow/data"` | Que los dos archivos están dentro de la imagen | Aparecen `etl_productos.py` y `productos.csv` ([captura](evidencias/ok-imagen.png)) |
| Kubernetes | `minikube start --driver=docker` | Tener un clúster local | Nodo `minikube` en estado `Ready` |
| Kubernetes | `minikube image load airflow-etl:1.0` | Que Minikube tenga la imagen | Aparece en `minikube image ls` |
| Kubernetes | `kubectl apply -f k8s/airflow-deployment.yaml` | Arrancar Airflow con el Deployment | El pod queda `1/1 Running`, sin reinicios |
| Kubernetes | `kubectl port-forward deployment/airflow-etl 8083:8080` | Acceder a la interfaz desde mi ordenador | Airflow responde en `localhost:8083` y aparece `etl_productos` con sus tres tareas ([lista](evidencias/ok-k8s-dag-lista.png), [tareas](evidencias/ok-k8s-dag-tareas.png), [terminal](evidencias/ok-k8s-port-forward.png)) |
| Limpieza | `kubectl delete -f k8s/airflow-deployment.yaml` | Retirar el Deployment | `deployment.apps "airflow-etl" deleted` |
| Limpieza | `kubectl get pods` y `kubectl get nodes` | Que no queda el pod y el clúster sigue vivo | No hay pods; el nodo `minikube` sigue en `Ready` ([captura](evidencias/ok-k8s-limpieza.png)) |

Registra los comandos principales en orden. Incluye la ejecución del DAG, la
consulta a PostgreSQL, la prueba de persistencia, la construcción de la imagen
y la comprobación del Deployment. No pegues contraseñas ni tokens.
