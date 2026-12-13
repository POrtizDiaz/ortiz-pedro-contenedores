# Fallos y diagnóstico

| Síntoma | Diagnóstico: comando/log | Causa | Solución aplicada | Verificación |
|---|---|---|---|---|
| La tarea `cargar` del DAG `etl_productos` falla | Log de `cargar` en Airflow: `connection to server at "localhost", port 5432 failed: Connection refused` | `ETL_DB_HOST` valía `localhost`, que dentro del contenedor de Airflow es el propio contenedor y no PostgreSQL | Poner `postgres`, el nombre del servicio, en `.env`, `.env.example` y el valor por defecto de `docker-compose.yml`, y ejecutar `docker compose up -d` | Nueva ejecución del DAG con las tres tareas en Success |

Capturas antes de la corrección:

- [Lista de DAGs con la ejecución fallida](evidencias/fallo-dag-lista.png)
- [Tarea cargar en estado Failed](evidencias/fallo-tarea-cargar.png)

Capturas después de la corrección:

- [Salida de docker compose up -d](evidencias/ok-compose-up.png)
- [Lista de DAGs con la ejecución correcta](evidencias/ok-dag-lista.png)
- [Las tres tareas en estado Success](evidencias/ok-tareas.png)

Registra el fallo real que encuentres en la configuración inicial y cualquier
otro problema relevante. Si algo funciona a la primera, documenta esa
comprobación en `COMANDOS.md`; no inventes errores.
