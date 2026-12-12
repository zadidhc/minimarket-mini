# Arquitectura Hexagonal, Variabilidad y Relación con el Esquema de datos

## 1. Arquitectura elegida y justificación

El miniproducto **minimarket-mini** adopta un **monolito modular con arquitectura hexagonal (Puertos y Adaptadores)**.

Esta elección responde a las necesidades concretas del proyecto:

- **Simplicidad operativa adecuada al alcance:** un monolito modular evita la sobrecarga de red, despliegue distribuido y consistencia eventual propia de los microservicios, manteniendo los módulos de negocio desacoplados internamente.
- **Aislamiento de la lógica de negocio:** las reglas de validación de productos, prefijos de códigos internos y errores de dominio no dependen de Express 5 ni de Prisma 7.
- **Sustituibilidad de la persistencia:** el núcleo de aplicación define un puerto (`CatalogRepository`) que permite alternar entre PostgreSQL 18 (mediante Prisma) y un repositorio en memoria sin modificar los casos de uso.

## 2. Responsabilidades de cada capa

En `backend/src/`, el módulo `catalog` y la configuración se estructuran en cuatro áreas:

| Capa / Carpeta | Responsabilidad | Archivos clave |
| --- | --- | --- |
| `domain/` | Entidades de catálogo, reglas de validación, cálculo de prefijos y errores de dominio puros, sin dependencias de frameworks ni base de datos. | `backend/src/modules/catalog/domain/Product.ts` |
| `application/` | Casos de uso del catálogo (`CatalogService`) y contratos de salida (`CatalogRepository`). Orquesta el flujo invocando reglas de dominio y puertos. | `backend/src/modules/catalog/application/use-cases/CatalogService.ts`, `backend/src/modules/catalog/application/ports/CatalogRepository.ts` |
| `infrastructure/` | Adaptadores primarios (rutas HTTP en Express) y adaptadores secundarios (persistencia con Prisma 7 sobre PostgreSQL 18 o almacenamiento en memoria). | `backend/src/modules/catalog/infrastructure/http/catalogRoutes.ts`, `backend/src/modules/catalog/infrastructure/persistence/PrismaCatalogRepository.ts`, `MemoryCatalogRepository.ts` |
| `config/` y `shared/` | Composición de dependencias, lectura de entorno y manejo transversal de errores HTTP. | `backend/src/config/catalogContainer.ts`, `backend/src/config/env.ts`, `backend/src/shared/http/error-handler.ts` |

### Aplicación de principios SOLID

- **Responsabilidad única (SRP):** la validación de invariantes reside en `validateProduct`, la resolución de prefijos en `resolveCategoryCodePrefix`, la coordinación en `CatalogService`, la serialización HTTP en `catalogRoutes` y el acceso a datos en cada repositorio.
- **Inversión de dependencias (DIP):** `CatalogService` depende únicamente de la interfaz `CatalogRepository` ubicada en `application/ports/`, no de `PrismaClient` ni de `MemoryCatalogRepository`. La selección concreta ocurre en el borde de composición (`catalogContainer.ts`).

## 3. Punto de variabilidad (Prisma / Memoria)

El punto de variabilidad se resuelve en `backend/src/config/catalogContainer.ts` mediante la variable de entorno `PERSISTENCE`:

- `PERSISTENCE=prisma` (valor por defecto en el contenedor `backend`): instancia `PrismaCatalogRepository` conectado exclusivamente al servicio `db:5432` (`minimarket_db`) mediante `@prisma/adapter-pg`.
- `PERSISTENCE=memory`: instancia `MemoryCatalogRepository`, manteniendo las cinco categorías base y los productos únicamente en memoria RAM durante la ejecución, sin realizar escrituras en PostgreSQL.

Ambos adaptadores implementan `CatalogRepository` con las mismas reglas funcionales: generación automática y correlativa de código por prefijo, inmutabilidad del código al editar la categoría y protección del cambio de `tracksExpiration` cuando existen existencias o movimientos asociados.

## 4. Propiedades de mantenibilidad: demostradas vs. objetivos de diseño

Para evitar afirmaciones no respaldadas, se distingue explícitamente qué se comprobó en la implementación actual y qué constituye un objetivo de diseño a futuro:

- **Demostrado realmente en código y pruebas:**
  - *Intercambiabilidad de adaptadores sin tocar casos de uso:* `CatalogService` y `createApp(repo)` operan con `MemoryCatalogRepository` en las pruebas automatizadas de Vitest y en la verificación con `PERSISTENCE=memory`, y con `PrismaCatalogRepository` en el servicio Docker contra PostgreSQL 18, sin modificar `CatalogService.ts`.
  - *Testabilidad aislada:* las 7 pruebas en Vitest validan reglas de dominio, generación concurrente de códigos, invariabilidad del código al cambiar categoría, bloqueo de `tracksExpiration` y flujo HTTP completo sin requerir una instancia de PostgreSQL levantada.
  - *Localización de cambios de validación y UX:* al ajustar el mensaje de validación de precio y la etiqueta de control de vencimiento, los cambios quedaron acotados a `Product.ts` y `App.tsx`.
- **Objetivos del diseño (no ejercitados todavía en este miniproducto):**
  - *Extensibilidad modular:* incorporar futuros módulos (`inventory`, `stock_receipts`, `sales`) dentro del mismo monolito modular manteniendo fronteras limpias entre dominios.
  - *Evolución de adaptadores:* incorporar otro motor de base de datos o capa de caché sin reescribir la lógica de negocio del catálogo.

## 5. Relación con el Esquema PostgreSQL del minimarket

El proyecto reutiliza mediante introspección (`prisma db pull` con Prisma 7) el esquema oficial (`db/init/01-schema.sql`), compuesto por **30 tablas y 4 vistas**, sin alterarlo:

- El CRUD opera sobre `public.categories` y `public.products`.
- Se respetan las restricciones existentes de:
  - `UNIQUE (code)` y `UNIQUE (barcode)` en `products`.
  - Restricciones `CHECK` sobre `sale_price > 0`, `promotional_price <= sale_price`, vigencia completa de promoción (`promotion_start_at < promotion_end_at`), `status` (`ACTIVO` / `INACTIVO`) y `default_vat_affectation` (`GRAVADO` / `EXONERADO` / `INAFECTO`).
  - Generación concurrente segura de `code` en PostgreSQL mediante `pg_advisory_xact_lock` por prefijo dentro de `$transaction`.
  - Consulta previa sobre `public.inventories` (`quantity_on_hand > 0`) y `public.inventory_movements` antes de permitir cambiar `tracks_expiration` al editar un producto.

## 6. Distinción funcional: Catálogo vs. Inventario Inicial y Entrada de Mercadería

Para mantener claro el alcance del miniproducto frente al sistema integral, se distinguen tres procesos:

### A. Registro de productos *(Implementado en el miniproducto)*
- Crea y administra productos dentro del catálogo.
- **No registra cantidades ni fechas de vencimiento.**
- El código interno (`code`) se genera automáticamente en el backend por prefijo de categoría (`ABA`, `BEB`, `LAC`, `SNK`, `LIM`) y permanece estable si se modifica la categoría posteriormente.
- Un producto puede existir en el catálogo aunque todavía no tenga existencias en sucursal.
- La casilla `Controlar vencimiento por lote` únicamente modifica el indicador `tracksExpiration`.

### B. Inventario inicial *(Funcionalidad prevista — NO implementada en este miniproducto)*
- Permitirá cargar la mercadería con la que ya cuenta una sucursal al iniciar el uso del sistema, sin exigir proveedor.
- Según el diseño, se registrará como movimientos `ENTRADA` con motivo `INVENTARIO_INICIAL`.
- Permitirá incorporar productos nuevos sin movimientos previos en esa sucursal (no será un botón único global para todo el negocio) y evitará duplicar existencias ya cargadas.
- Cuando un producto ya cuente con movimientos, las diferencias posteriores deberán corregirse mediante ajustes autorizados.
- Para productos con `tracks_expiration = true`, requerirá registrar lotes (`batches`) con fecha de vencimiento y cantidades.

### C. Entrada de mercadería *(Funcionalidad prevista — NO implementada en este miniproducto)*
- Corresponderá a la recepción de productos provenientes de proveedores (`stock_receipts` y `stock_receipt_items`).
- Registrará cantidades, costos unitarios y lotes cuando el producto controle vencimiento.
- Actualizará las existencias en `inventories` y `inventory_movements` únicamente al confirmar la recepción (`RECIBIDA`).
- En el sistema completo podrá ofrecer la creación rápida de un producto nuevo sin abandonar la pantalla de recepción.
