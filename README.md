# Minimarket Mini — CRUD de Productos

Miniproducto de Investigación Formativa correspondiente a la **Unidad IV** del curso **Diseño Detallado de Software**. Implementa un CRUD completo de productos para un sistema de minimarket aplicando una arquitectura de **monolito modular con arquitectura hexagonal** y ejecutándose íntegramente con **Docker Compose**.

---

## Descripción y alcance del miniproducto

El sistema permite administrar el catálogo de productos del minimarket:

- Consultar categorías y listar productos con paginación, búsqueda por nombre/código/código de barras y filtros por categoría y estado (`ACTIVO`, `INACTIVO`, `TODOS`).
- Registrar nuevos productos con generación automática y correlativa del código interno por prefijo de categoría (`ABA`, `BEB`, `LAC`, `SNK`, `LIM`), protegida frente a concurrencia.
- Editar productos preservando estable su código interno aunque se modifique la categoría, y protegiendo el campo `Controlar vencimiento por lote` (`tracksExpiration`) cuando el producto ya cuenta con existencias o movimientos en base de datos.
- Desactivar y reactivar productos sin eliminar registros históricos.

## Tecnologías empleadas

- **Arquitectura:** Monolito modular con arquitectura hexagonal (Puertos y Adaptadores).
- **Frontend:** React 19 + TypeScript + Vite 8.
- **Backend:** Node.js 24 + Express 5 + TypeScript (ESM estricto).
- **ORM:** Prisma 7 (`7.10.1`, con `@prisma/adapter-pg` y `pg`).
- **Base de datos:** PostgreSQL 18 (esquema oficial V5 con 30 tablas y 4 vistas).
- **Pruebas:** Vitest 5.
- **Infraestructura:** Docker y Docker Compose (servicios `db`, `backend` y `frontend`).

## Arquitectura hexagonal y estructura de carpetas

```text
minimarket-mini/
├── backend/
│   ├── Dockerfile
│   ├── package.json
│   ├── prisma/
│   │   └── schema.prisma               # Introspección V5 (30 modelos)
│   ├── prisma7.config.ts
│   ├── src/
│   │   ├── app.ts                      # Composición Express y middlewares
│   │   ├── server.ts                   # Punto de entrada HTTP
│   │   ├── config/
│   │   │   ├── env.ts                  # Lectura y validación de variables
│   │   │   └── catalogContainer.ts     # Selección Prisma / memoria
│   │   ├── shared/http/
│   │   │   └── error-handler.ts        # Manejo transversal de errores HTTP
│   │   └── modules/catalog/
│   │       ├── domain/Product.ts       # Entidades, invariantes y prefijos
│   │       ├── application/
│   │       │   ├── ports/CatalogRepository.ts
│   │       │   └── use-cases/CatalogService.ts
│   │       └── infrastructure/
│   │           ├── http/catalogRoutes.ts
│   │           └── persistence/
│   │               ├── MemoryCatalogRepository.ts
│   │               └── PrismaCatalogRepository.ts
│   └── tests/
│       ├── catalog.test.ts             # Pruebas unitarias de dominio y servicio
│       └── http.test.ts                # Prueba de integración HTTP en memoria
├── frontend/
│   ├── Dockerfile
│   ├── vite.config.ts                  # Proxy /api -> http://backend:3000
│   └── src/
│       ├── App.tsx                     # Listado, filtros, tarjetas y formulario
│       └── styles.css                  # Estilos responsive y accesibilidad
├── db/init/
│   ├── 01-schema.sql                   # Esquema PostgreSQL V5 (sin modificar)
│   └── 02-seed.sql                     # 5 categorías y 10 productos ficticios
├── docs/
│   ├── arquitectura/                   # Decisiones arquitectónicas y V5
│   ├── diseno/                         # Pantallas, UX, accesibilidad y pruebas
│   └── evidencias/                     # Convención y guía de capturas
├── compose.yaml                        # Orquestación de db, backend y frontend
├── .env.example                        # Variables de entorno de ejemplo
└── README.md
```

## Requisitos para ejecutarlo

- **Git**
- **Docker Desktop** con soporte para **Docker Compose**

No es necesario instalar Node.js, npm, Prisma ni PostgreSQL directamente en Windows. La base de datos en contenedor escucha en `127.0.0.1:5434` para no interferir con ninguna instancia local en el puerto `5432`.

## Instalación y ejecución con Docker Compose

1. Copia [.env.example](./.env.example) a `.env` en la raíz del proyecto y configura las variables `POSTGRES_DB`, `POSTGRES_USER` y `POSTGRES_PASSWORD`.
2. Levanta los tres servicios (`db`, `backend` y `frontend`):

```bash
docker compose up -d --build
```

3. Verifica el estado de los contenedores:

```bash
docker compose ps
```

4. Accesos locales:
   - **Frontend (React + Vite):** `http://localhost:5173`
   - **Backend Healthcheck:** `http://127.0.0.1:3000/health`
   - **PostgreSQL 18 (Docker):** `127.0.0.1:5434`

### Detener o reiniciar contenedores (diferencias importantes)

- `docker compose stop`: detiene los contenedores manteniendo intactos red y volúmenes.
- `docker compose down`: detiene y elimina contenedores y red, **conservando el volumen de datos (`minimarket_pgdata`)**.
- `docker compose down -v`: **elimina también los volúmenes y borra todos los datos de PostgreSQL**; usar únicamente si se requiere reinicializar desde cero con `01-schema.sql` y `02-seed.sql`.

## Comandos para pruebas y compilación

```bash
# Pruebas automatizadas del backend (Vitest)
docker compose exec backend npm test

# Verificación de tipos y compilación TypeScript del backend
docker compose exec backend npm run typecheck
docker compose exec backend npm run build

# Verificación de tipos y compilación de producción del frontend
docker compose exec frontend npm run build
```

## Selección de persistencia (Prisma / Memoria)

El contenedor `backend` selecciona el adaptador de salida en `backend/src/config/catalogContainer.ts` mediante la variable `PERSISTENCE`:

- `PERSISTENCE=prisma` *(por defecto)*: usa `PrismaCatalogRepository` conectado a PostgreSQL 18 (`db:5432`).
- `PERSISTENCE=memory`: usa `MemoryCatalogRepository` sin modificar los casos de uso (`CatalogService`) ni escribir en PostgreSQL.

Ejemplo de ejecución aislada con persistencia en memoria:

```bash
docker compose exec -e PERSISTENCE=memory backend npm test
```

## Limitaciones y funcionalidades no implementadas

- **Sin autenticación ni control de roles:** la gestión de usuarios, inicio de sesión y permisos queda fuera del alcance de este miniproducto.
- **Sin inventario inicial ni entrada de mercadería:** el registro de productos no solicita cantidades, costos ni fechas de vencimiento; los lotes (`batches`), existencias (`inventories`), movimientos (`inventory_movements`), proveedores, caja, ventas y comprobantes forman parte del sistema integral y no se implementan aquí (ver detalle en [docs/arquitectura/arquitectura-hexagonal-y-variabilidad.md](./docs/arquitectura/arquitectura-hexagonal-y-variabilidad.md)).
- **Documentación complementaria:**
  - [Arquitectura hexagonal, variabilidad y relación con V5](./docs/arquitectura/arquitectura-hexagonal-y-variabilidad.md)
  - [Diseño de pantallas y código automático](./docs/diseno/diseno-pantallas-productos.md)
  - [UX, accesibilidad, resultados de pruebas y guía de video](./docs/diseno/diseno-ux-accesibilidad-y-pruebas.md)
  - [Evidencias por etapa](./docs/evidencias/README.md)
