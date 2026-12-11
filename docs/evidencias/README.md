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

## Evidencias previstas para E2 y cierre funcional (E3 / Final)

- `E2-01-prisma-introspeccion.png`: salida de introspección de Prisma 7 (`prisma db pull`) y modelos `categories` / `products` en `backend/prisma/schema.prisma`.
- `E2-02-consulta-datos.png`: consulta de categorías y productos desde Prisma (`scripts-prisma-read.ts`).
- `E3-01-contenedores-funcionando.png`: los tres contenedores (`db`, `backend`, `frontend`) activos con `docker compose ps`.
- `E3-02-arquitectura-carpetas.png`: árbol de carpetas del monolito modular hexagonal (`domain`, `application`, `infrastructure`, `config`).
- `E3-03-listado-productos.png`: vista principal del catálogo en escritorio (`http://localhost:5173`) con búsqueda y filtros.
- `E3-04-registro-codigo-automatico.png`: registro de producto mostrando el aviso de código automático y el código generado tras guardar.
- `E3-05-formulario-validaciones.png`: formulario de producto con las cuatro secciones uniformes, la sección 4 corregida y validaciones debajo de cada campo.
- `E3-06-edicion-estado.png`: edición (conservando el código al cambiar categoría), desactivación y reactivación de un producto.
- `E3-07-vista-movil.png`: vista responsive móvil con tarjetas de productos.
- `E3-08-pruebas-vitest.png`: ejecución real de `docker compose exec backend npm test` (y compilación TypeScript).
- `E3-09-variabilidad-memoria.png`: comprobación de `PERSISTENCE=memory` sin escritura en PostgreSQL.
- `E3-10-historial-commits.png`: salida de `git log --oneline` y `git status` limpio.
