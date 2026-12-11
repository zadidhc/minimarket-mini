# Minimarket Mini — CRUD de Productos

Miniproducto de Investigación Formativa correspondiente a la **Unidad IV** del curso **Diseño Detallado de Software**. Implementa un CRUD completo de productos para un sistema de minimarket con una arquitectura de **monolito modular y arquitectura hexagonal**, y se ejecuta íntegramente con **Docker Compose**.

---

## Descripción y alcance del miniproducto

El sistema permite administrar el catálogo de productos del minimarket:

- Consultar categorías y listar productos con paginación, búsqueda por nombre/código/código de barras y filtros por categoría y estado (`ACTIVO`, `INACTIVO`, `TODOS`).
- Registrar nuevos productos con generación automática y correlativa del código interno por prefijo de categoría (`ABA`, `BEB`, `LAC`, `SNK`, `LIM`), protegida frente a concurrencia.
- Editar productos manteniendo su código interno aunque se cambie la categoría, y protegiendo el campo `Controlar vencimiento por lote` (`tracksExpiration`) cuando el producto ya tiene existencias o movimientos en la base de datos.
- Desactivar y reactivar productos sin eliminar registros históricos. Antes de desactivar, la interfaz pide confirmación mediante un modal reutilizable (`ConfirmDialog`).

## Tecnologías empleadas

- **Arquitectura:** Monolito modular con arquitectura hexagonal (Puertos y Adaptadores).
- **Frontend:** React 19 + TypeScript + Vite 8.
- **Backend:** Node.js 24 + Express 5 + TypeScript (ESM estricto).
- **ORM:** Prisma 7 (`7.10.1`, con `@prisma/adapter-pg` y `pg`).
- **Base de datos:** PostgreSQL 18 (esquema oficial V5 con 30 tablas y 4 vistas, ubicado en `db/init/01-schema.sql`).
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
│   ├── .env.example                    # Variables de ejemplo del backend (ver nota en persistencia)
│   ├── src/
│   │   ├── app.ts                      # Composición Express, /health y middlewares
│   │   ├── server.ts                   # Punto de entrada HTTP
│   │   ├── scripts-prisma-read.ts      # Script auxiliar: cuenta categorías y productos vía Prisma
│   │   ├── generated/prisma/           # Cliente Prisma generado (no versionado; ver instalación)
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
│   ├── index.html                      # Documento HTML base de Vite
│   ├── vite.config.ts                  # Proxy /api -> http://backend:3000
│   └── src/
│       ├── main.tsx                    # Punto de entrada de React
│       ├── App.tsx                     # Listado, filtros, tarjetas y formulario
│       ├── components/ui/
│       │   └── ConfirmDialog.tsx       # Modal reutilizable de confirmación
│       └── styles.css                  # Estilos responsive y accesibilidad
├── db/init/
│   ├── 01-schema.sql                   # Esquema PostgreSQL V5 (sin modificar)
│   └── 02-seed.sql                     # 5 categorías y 10 productos ficticios
├── docs/
│   ├── README.md                       # Índice de la documentación
│   ├── arquitectura/                   # Decisiones arquitectónicas y V5
│   ├── diseno/                         # Pantallas, UX, accesibilidad y pruebas
│   └── evidencias/                     # Convención y guía de capturas
├── compose.yaml                        # Orquestación de db, backend y frontend
├── .env.example                        # Variables de entorno de ejemplo
└── README.md
```

### Componente `ConfirmDialog`

`frontend/src/components/ui/ConfirmDialog.tsx` es el **modal reutilizable de confirmación** de la interfaz. Se basa en el elemento nativo `<dialog>` y recibe por propiedades el título, el mensaje, los textos de los botones, una variante visual (`default`, `warning` o `danger`) y un estado de carga. Al abrirse coloca el foco en el botón **Cancelar**; se cierra con la tecla Escape o con un clic fuera del cuadro y, al cerrarse, devuelve el foco al elemento que lo abrió. Mientras la acción está en curso (`loading`), los botones se deshabilitan y no se puede cerrar. Actualmente `App.tsx` lo usa para confirmar la desactivación de un producto.

## Requisitos para ejecutarlo

- **Git**
- **Docker Desktop** con soporte para **Docker Compose**

No es necesario instalar Node.js, npm, Prisma ni PostgreSQL directamente en Windows. La base de datos en contenedor escucha en `127.0.0.1:5434` para no interferir con ninguna instancia local en el puerto `5432`.

## Instalación y ejecución con Docker Compose

1. Abre **Docker Desktop** y espera a que el motor esté en ejecución (*Engine running*). Puedes comprobarlo con `docker version`: debe mostrar las secciones **Client** y **Server**.
2. Copia [.env.example](./.env.example) a `.env` en la raíz del proyecto y define las variables `POSTGRES_DB`, `POSTGRES_USER` y `POSTGRES_PASSWORD`:

```bash
# Linux / macOS / Git Bash
cp .env.example .env
# Windows PowerShell
copy .env.example .env
```

3. Construye las imágenes y levanta los tres servicios (`db`, `backend` y `frontend`):

```bash
docker compose up -d --build
```

> **Cliente de Prisma.** Al iniciar, el contenedor `backend` ejecuta `npx prisma generate` antes de `npm run dev` (ver `backend/Dockerfile`). Es necesario porque `compose.yaml` monta la carpeta `./backend` sobre `/app` para el desarrollo en caliente, y ese montaje oculta el cliente generado durante la construcción de la imagen (`backend/src/generated/prisma` está en `.gitignore`, por lo que no existe en una copia recién clonada). El cliente queda en `backend/src/generated/prisma` de tu carpeta local y Git lo ignora.

4. Verifica el estado de los contenedores. `minimarket-db` y `minimarket-backend` deben aparecer como **healthy** y el frontend como **Up**:

```bash
docker compose ps
```

5. Accesos locales:
   - **Frontend (React + Vite):** `http://localhost:5173`
   - **Backend Healthcheck:** `http://127.0.0.1:3000/health` (responde `{"status":"ok","service":"minimarket-backend"}`)
   - **PostgreSQL 18 (Docker):** `127.0.0.1:5434`

### Detener o reiniciar contenedores (diferencias importantes)

- `docker compose stop`: detiene los contenedores manteniendo intactos red y volúmenes.
- `docker compose down`: detiene y elimina contenedores y red, **conservando el volumen de datos (`minimarket_pgdata`)**.
- `docker compose down -v`: **elimina también los volúmenes**, es decir, borra todos los datos de PostgreSQL y los volúmenes de `node_modules`. Úsalo solo si necesitas reinicializar la base desde cero con `01-schema.sql` y `02-seed.sql`.

### Solución de problemas frecuentes

| Síntoma | Causa probable | Qué hacer |
|---|---|---|
| `failed to connect to the docker API ... dockerDesktopLinuxEngine` | Docker Desktop no está abierto o no terminó de iniciar | Abrir Docker Desktop y esperar a *Engine running* |
| `minimarket-backend` en estado *unhealthy* | Error al iniciar el backend (por ejemplo, la base de datos aún no responde o falla `prisma generate`) | Revisar `docker compose logs backend --tail 50` y volver a ejecutar `docker compose up -d` |
| Ver los errores del backend | — | `docker compose logs backend --tail 50` |

## Comandos para pruebas y compilación

Requieren que los contenedores estén levantados.

```bash
# Pruebas automatizadas del backend (Vitest)
docker compose exec backend npm test

# Verificación de tipos y compilación TypeScript del backend
docker compose exec backend npm run typecheck
docker compose exec backend npm run build

# Verificación de tipos y compilación de producción del frontend
docker compose exec frontend npm run build
```

El frontend no tiene pruebas automatizadas propias: `frontend/package.json` solo define los scripts `dev`, `build` y `preview`.

## Persistencia: PostgreSQL con Prisma frente a memoria

Gracias a la arquitectura hexagonal, los casos de uso (`CatalogService`) dependen solo del puerto `CatalogRepository`. Existen dos adaptadores de salida que implementan ese puerto:

| Aspecto | `PrismaCatalogRepository` | `MemoryCatalogRepository` |
|---|---|---|
| Dónde guarda los datos | PostgreSQL 18 (`db:5432`) mediante Prisma 7 | Estructuras en la memoria del proceso Node.js |
| ¿Los datos persisten? | Sí, en el volumen `minimarket_pgdata` | No, se pierden al reiniciar el proceso |
| Datos iniciales | 5 categorías y 10 productos de `db/init/02-seed.sql` | Las 5 categorías definidas en el adaptador y ningún producto |
| Uso actual | Backend levantado con `docker compose up` | Pruebas automatizadas de `backend/tests/` |

**Cómo se elige el adaptador.** `backend/src/config/catalogContainer.ts` lee la variable de entorno `PERSISTENCE`:

- Si no está definida o vale `prisma`, usa `PrismaCatalogRepository` y exige `DATABASE_URL`. Es el valor que propone `backend/.env.example`.
- Si vale `memory`, usa `MemoryCatalogRepository` y no escribe en PostgreSQL.
- Cualquier otro valor detiene el backend con el error `PERSISTENCE inválido`.

`compose.yaml` no define `PERSISTENCE`, por lo que **el backend en Docker Compose usa Prisma y PostgreSQL**. Para ejecutar el servidor en memoria habría que definir `PERSISTENCE=memory` en el entorno del servicio `backend`; esa configuración no viene incluida en el repositorio.

**Pruebas y persistencia.** Las pruebas (`catalog.test.ts` y `http.test.ts`) crean directamente un `MemoryCatalogRepository`, de modo que **no dependen de la variable `PERSISTENCE` ni de PostgreSQL**: ejecutar `docker compose exec -e PERSISTENCE=memory backend npm test` da el mismo resultado que `docker compose exec backend npm test`. Las pruebas automatizadas no cubren el adaptador Prisma. Para revisar manualmente la conexión Prisma–PostgreSQL existe el script auxiliar `backend/src/scripts-prisma-read.ts`, que cuenta categorías y productos (con el seed inicial deberían ser 5 y 10):

```bash
docker compose exec backend npx tsx src/scripts-prisma-read.ts
```

**Comprobar qué adaptador se selecciona.** Con los contenedores levantados, este comando imprime el adaptador elegido según `PERSISTENCE` y cuántas categorías devuelve. Solo lee datos:

```bash
# Modo Prisma (por defecto): PrismaCatalogRepository y las categorías de PostgreSQL
docker compose exec backend npx tsx -e "(async()=>{const m=await import('/app/src/config/catalogContainer.ts');const r=m.catalogRepository();console.log(r.constructor.name,(await r.categories()).length)})()"

# Modo memoria: MemoryCatalogRepository y las 5 categorías definidas en el adaptador
docker compose exec -e PERSISTENCE=memory backend npx tsx -e "(async()=>{const m=await import('/app/src/config/catalogContainer.ts');const r=m.catalogRepository();console.log(r.constructor.name,(await r.categories()).length)})()"
```

## Limitaciones y funcionalidades no implementadas

- **Sin autenticación ni control de roles:** la gestión de usuarios, inicio de sesión y permisos queda fuera del alcance de este miniproducto.
- **Sin inventario inicial ni entrada de mercadería:** el registro de productos no solicita cantidades, costos ni fechas de vencimiento. Los lotes (`batches`), existencias (`inventories`), movimientos (`inventory_movements`), proveedores, caja, ventas y comprobantes forman parte del sistema integral y no se implementan aquí (ver el detalle en [docs/arquitectura/arquitectura-hexagonal-y-variabilidad.md](./docs/arquitectura/arquitectura-hexagonal-y-variabilidad.md)).

## Documentación complementaria

- [Arquitectura hexagonal, variabilidad y relación con V5](./docs/arquitectura/arquitectura-hexagonal-y-variabilidad.md)
- [Diseño de pantallas y código automático](./docs/diseno/diseno-pantallas-productos.md)
- [UX, accesibilidad, resultados de pruebas y guía de video](./docs/diseno/diseno-ux-accesibilidad-y-pruebas.md)
- [Evidencias por etapa](./docs/evidencias/README.md)
