# Minimarket Mini — CRUD de Productos

Miniproducto de Investigación Formativa correspondiente a la **Unidad IV** del curso **Diseño Detallado de Software**. El proyecto implementa un CRUD de productos para un sistema de minimarket aplicando una arquitectura de **monolito modular con arquitectura hexagonal**.

> **Estado actual:** Etapa **E1 (Backend inicial con Express 5, TypeScript ESM y Node.js 24 en Docker Compose)**. El servicio `backend` responde en `GET /health` junto a `db` (PostgreSQL 18 con esquema V5). Prisma, el CRUD de productos y el frontend quedan pendientes para etapas posteriores.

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

> **Nota sobre frontend y Prisma:** La inicialización de `frontend/`, su `Dockerfile` y la integración con Prisma 7 quedan pendientes para etapas posteriores.

## Ejecución

### Iniciar y verificar servicios (D1 + E1)
```bash
# Validar configuración de Compose
docker compose config

# Levantar la base de datos y el backend en segundo plano (reconstruyendo si cambió package.json/Dockerfile)
docker compose up -d --build

# Verificar estado y healthcheck de ambos contenedores
docker compose ps

# Probar el endpoint de salud del backend
curl http://127.0.0.1:3000/health

# Verificar compilación estricta de TypeScript dentro del contenedor
docker compose exec backend npm run typecheck
docker compose exec backend npm run build
```

- El servicio `db` queda accesible únicamente en `127.0.0.1:5434` (puerto interno `5432`), evitando conflictos con cualquier PostgreSQL instalado en el puerto `5432` de Windows.
- El servicio `backend` queda accesible en `127.0.0.1:3000` con *bind mount* (`./backend:/app`) y recarga automática mediante `tsx watch`.

### Detener y limpiar el entorno (diferencias clave)
- **`docker compose stop`:** Detiene los contenedores en ejecución sin eliminarlos ni borrar redes ni volúmenes. Al volver a ejecutar `docker compose up -d db` (o `docker compose start db`), el contenedor conserva exactamente los mismos datos.
- **`docker compose down`:** Detiene y **elimina los contenedores y la red** creados por Compose, pero **conserva el volumen persistente (`minimarket_pgdata`)**. Al levantar nuevamente `db`, los datos previos permanecen intactos y `/docker-entrypoint-initdb.d` no vuelve a ejecutarse.
- **`docker compose down -v`:** Detiene y elimina contenedores, red **y los volúmenes declarados (`minimarket_pgdata`)**, **borrando todos los datos almacenados en PostgreSQL**. Úsalo únicamente cuando necesites reiniciar la base de datos desde cero y volver a ejecutar `01-schema.sql` y `02-seed.sql`.

> **Pendiente para etapas posteriores:** Conexión con Prisma 7, implementación del CRUD de productos y servicio `frontend` (React + Vite).

### Decisión funcional vigente para el CRUD de productos (etapas posteriores)
- El código interno (`code`) se generará automáticamente en el backend al registrar un producto, manteniendo el formato correlativo por categoría (`ABA-001`, `BEB-001`, `LAC-001`, `SNK-001`, `LIM-001`).
- Permanecerá estable aunque se cambie la categoría posteriormente y contará con protección contra duplicados ante registros concurrentes. Ver detalle en [docs/diseno/diseno-pantallas-productos.md](./docs/diseno/diseno-pantallas-productos.md).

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
