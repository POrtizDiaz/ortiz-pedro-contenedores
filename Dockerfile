FROM apache/airflow:3.3.1-python3.14

# TODO (ejercicio 6): añade los dos COPY del DAG y del CSV.
COPY ./dags /opt/airflow/dags
COPY ./data /opt/airflow/data