# Minimarket Mini — CRUD de Productos

Miniproducto de Investigación Formativa correspondiente a la **Unidad IV** del curso **Diseño Detallado de Software**. El proyecto implementa un CRUD de productos para un sistema de minimarket aplicando una arquitectura de **monolito modular con arquitectura hexagonal**.

> **Estado actual:** Etapa **D1 (PostgreSQL 18 con Docker Compose)**. Base de datos PostgreSQL 18 configurada en contenedor aislado (`127.0.0.1:5434:5432`) con el esquema oficial V5 (30 tablas y 4 vistas) y datos semilla ficticios. Backend y frontend siguen pendientes para etapas posteriores.

---

## Propósito académico

Aplicar principios de diseño detallado de software, separación de responsabilidades, inversión de dependencias y variabilidad de adaptadores de persistencia en un sistema web completo, reproducible y verificable mediante pruebas automatizadas.

## Tecnologías previstas

- **Arquitectura:** Monolito modular con arquitectura hexagonal (Puertos y Adaptadores).
- **Frontend:** React + TypeScript + Vite.
- **Backend:** Node.js + Express + TypeScript.
- **ORM:** Prisma 7 (con versión fijada en etapas posteriores).
- **Base de datos:** PostgreSQL 18.
- **Pruebas:** Vitest.
- **Infraestructura:** Docker y Docker Compose.
- **Variabilidad:** Persistencia intercambiable mediante Prisma (PostgreSQL) o repositorio en memoria.

## Arquitectura y ejecución prevista con Docker Compose

**Docker Compose será el entorno principal de desarrollo**, no únicamente un mecanismo de empaquetado para entrega:

- Frontend, backend y PostgreSQL 18 se ejecutarán dentro de contenedores independientes.
- Los archivos fuente residirán en el directorio local de trabajo y se editarán desde el entorno anfitrión, conectándose a los contenedores mediante *bind mounts*, *hot reload* y volúmenes apropiados para evitar reconstrucciones innecesarias.
- No se requerirá instalar Node.js, npm, Prisma ni PostgreSQL directamente en Windows para ejecutar la aplicación.
- Cualquier base PostgreSQL instalada previamente en el equipo anfitrión permanecerá intacta; el contenedor de base de datos trabajará de forma aislada con una copia de su esquema.

---

## Instalación

### Requisitos previos
- **Git** y **Docker Desktop** (con Docker Compose v2/v5).
- No es necesario instalar Node.js, Prisma ni PostgreSQL directamente en el anfitrión.

### Configuración de entorno para base de datos (Etapa D1)
1. Copia el archivo de ejemplo [.env.example](./.env.example) a `.env` en la raíz del repositorio y define las credenciales locales:
   - `POSTGRES_DB`
   - `POSTGRES_USER`
   - `POSTGRES_PASSWORD`
2. El archivo `.env` está excluido de Git mediante [.gitignore](./.gitignore); nunca publiques contraseñas reales en el repositorio.
3. El esquema inicial [db/init/01-schema.sql](./db/init/01-schema.sql) y el seed ficticio [db/init/02-seed.sql](./db/init/02-seed.sql) se montan en `/docker-entrypoint-initdb.d` y se ejecutan automáticamente solo cuando el volumen de datos se inicializa por primera vez.

> **Nota sobre backend y frontend:** La inicialización de `backend/` y `frontend/` y sus respectivos `Dockerfile` quedan pendientes para etapas posteriores.

## Ejecución

### Iniciar y verificar la base de datos PostgreSQL 18 (D1)
```bash
# Validar configuración de Compose
docker compose config

# Levantar únicamente el servicio de base de datos en segundo plano
docker compose up -d db

# Verificar estado y healthcheck
docker compose ps
```

El servicio `db` queda accesible únicamente desde el equipo local en `127.0.0.1:5434` (puerto interno `5432` del contenedor), evitando conflictos con cualquier PostgreSQL instalado en el puerto `5432` de Windows.

### Detener y limpiar el entorno (diferencias clave)
- **`docker compose stop`:** Detiene los contenedores en ejecución sin eliminarlos ni borrar redes ni volúmenes. Al volver a ejecutar `docker compose up -d db` (o `docker compose start db`), el contenedor conserva exactamente los mismos datos.
- **`docker compose down`:** Detiene y **elimina los contenedores y la red** creados por Compose, pero **conserva el volumen persistente (`minimarket_pgdata`)**. Al levantar nuevamente `db`, los datos previos permanecen intactos y `/docker-entrypoint-initdb.d` no vuelve a ejecutarse.
- **`docker compose down -v`:** Detiene y elimina contenedores, red **y los volúmenes declarados (`minimarket_pgdata`)**, **borrando todos los datos almacenados en PostgreSQL**. Úsalo únicamente cuando necesites reiniciar la base de datos desde cero y volver a ejecutar `01-schema.sql` y `02-seed.sql`.

> **Pendiente para etapas posteriores:** Comandos de `docker compose` para levantar el backend Express y el frontend React + Vite.

## Pruebas *(Pendiente)*

> Pendiente de configuración de Vitest y suites de pruebas unitarias e integración para dominio, casos de uso y adaptadores.

## Arquitectura *(Pendiente)*

> Pendiente de detalle de diagramas, contratos de casos de uso y estructura final de módulos. Por ahora, el módulo `catalog` establece la separación base en `domain/`, `application/` e `infrastructure/`.

## Variabilidad de persistencia *(Pendiente)*

> Pendiente de implementación de puertos de repositorio y selección configurable entre el adaptador en memoria y el adaptador Prisma sobre PostgreSQL 18.

## Limitaciones

- **Autenticación y autorización fuera de alcance:** La gestión de usuarios, inicio de sesión, sesiones y control de acceso quedan explícitamente fuera de este miniproducto.
- **Alcance funcional acotado:** Enfocado en el CRUD de productos del módulo de catálogo.
- **Desarrollo individual:** Diseñado y documentado para ejecución individual con trazabilidad por etapas en [`docs/evidencias/`](./docs/evidencias/README.md).
