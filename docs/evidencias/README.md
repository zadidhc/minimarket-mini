# Convención de Evidencias por Etapa

En este directorio se almacenan las capturas de pantalla y registros visuales requeridos para el **Informe de Investigación Formativa**.

## Convención de nombres

Usar el siguiente formato de nombre para cada archivo:

```text
E<etapa>-<orden>-<descripcion-corta>.png
```

Donde:
- `E<etapa>` / `D<etapa>`: identificador de la etapa (por ejemplo, `E0`, `D1`, `E1`, `E2`, etc.).
- `<orden>`: número correlativo de dos dígitos (`01`, `02`, `03`, ...).
- `<descripcion-corta>`: resumen en minúsculas y separado por guiones (`entorno-versiones`, `estructura-repositorio`, `primer-commit`).

## Reglas de registro

1. Capturar únicamente salidas verificadas en el entorno real de trabajo.
2. Evitar exponer credenciales, tokens o contraseñas reales en las capturas.
3. Conservar las imágenes directamente dentro de `docs/evidencias/` (o subcarpetas por etapa si el volumen crece en etapas posteriores, manteniendo el prefijo `E<etapa>-NN-`).

## Evidencias previstas para E0

- `E0-01-entorno-versiones.png`: versiones de Git y Docker, y herramientas locales opcionales.
- `E0-02-estructura-repositorio.png`: árbol de carpetas inicial del repositorio.
- `E0-03-primer-commit.png`: información y estado del primer commit (`git status` y `git log`).

## Evidencias previstas para D1

- `D1-01-docker-postgresql.png`: Docker Desktop con el contenedor PostgreSQL funcionando.
- `D1-02-compose-servicios.png`: terminal con `docker compose ps`.
- `D1-03-esquema-v5.png`: comprobación del esquema V5 y sus 30 tablas y 4 vistas.
- `D1-04-datos-prueba.png`: consulta de categorías y productos ficticios registrados.

## Evidencias previstas para E1

- `E1-01-backend-docker.png`: backend ejecutándose en Docker (`docker compose ps` y logs).
- `E1-02-health.png`: respuesta correcta de `GET /health` (`HTTP 200` y JSON).
- `E1-03-estructura-backend.png`: archivos creados en `backend/`, mostrando su ubicación y propósito.
