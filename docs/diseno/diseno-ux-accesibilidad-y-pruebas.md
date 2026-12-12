# Diseño UX, Accesibilidad y Resultados de Pruebas

## 1. Aplicación de leyes de Gestalt, heurísticas de Nielsen, diseño responsive y accesibilidad

La interfaz web (`frontend/src/App.tsx` y `frontend/src/styles.css`) se diseñó manteniendo claridad operativa para un usuario de minimarket:

### Leyes de la Gestalt
- **Región común y uniformidad:** el formulario se organiza en cuatro bloques `<fieldset>` con bordes uniformes (`1.5px solid #aab8af`), fondo blanco (`#ffffff`) y títulos en pestañas discretas (`<legend>`), agrupando sin ruido visual:
  1. `1. Identificación`
  2. `2. Precio e impuestos`
  3. `3. Promoción`
  4. `4. Control de vencimiento`
- **Proximidad:** cada etiqueta, campo y texto de ayuda o validación comparte un contenedor vertical estrecho (`gap: 6px`), vinculando visualmente el mensaje de error con el control al que pertenece.

### Heurísticas de usabilidad de Nielsen
- **Visibilidad del estado del sistema:** indicadores de carga (`Cargando catálogo…`), estado de guardado (`Guardando…`), conteo en vivo de resultados y etiquetas de estado (`Activo` / `Inactivo`).
- **Prevención y recuperación frente a errores:** confirmación explícita antes de desactivar un producto y antes de descartar cambios sin guardar al volver al listado; validaciones claras debajo de cada campo sin anteponer signos `!` y mensajes de precio breves sin exponer máximos técnicos internos.
- **Control y libertad del usuario:** enlace para limpiar filtros activos y retorno explícito al listado (`Volver al listado` / `Cancelar`).
- **Correspondencia con el lenguaje del usuario:** etiquetas comprensibles en español (*Unidad de venta*, *Precio de venta al público*, *Controlar vencimiento por lote*, con explicación clara de que el código interno se genera automáticamente al registrar).

### Diseño responsive
- **Escritorio (`>= 1024px`):** barra de filtros en 3 columnas, tabla completa con precios alineados a la derecha y formulario de 2 columnas.
- **Tablet (`768px–1023px`):** ajuste proporcional de columnas de filtros, ocultamiento progresivo de columna secundaria en tabla y márgenes fluidos.
- **Móvil (`<= 767px`):** transición de tabla a tarjetas individuales (`.cards`), formulario en una sola columna, tipografía de entrada de `16px` para evitar zoom automático en dispositivos móviles y barra de acciones fija al pie del formulario.

### Accesibilidad
- Enlace de salto al contenido (`Saltar al contenido`), landmarks semánticos (`<header>`, `<main>`, `<nav>`), y foco programático en encabezados y resumen de errores (`role="alert"` con enlaces directos `#campo`).
- Asociación explícita `htmlFor` / `id` en todos los campos, `aria-invalid` y `aria-describedby` vinculados al mensaje de ayuda o error, y regiones `aria-live="polite"` para el conteo de resultados.
- Áreas interactivas de al menos `44px` de alto, foco visible (`outline: 3px solid #1d4ed8`), y contraste diferenciado en botones (`Editar`, `Desactivar`, `Reactivar`, `Nuevo producto`).

---

## 2. Resultados reales de las pruebas ejecutadas

Todas las verificaciones se ejecutaron dentro de los contenedores Docker del proyecto tras los cambios finales:

| Verificación | Comando ejecutado | Resultado observado |
| --- | --- | --- |
| Compilación TypeScript backend (`typecheck`) | `docker compose exec -T backend npm run typecheck` | Aprobado (código de salida `0`, sin errores). |
| Compilación JS backend (`build`) | `docker compose exec -T backend npm run build` | Aprobado (código de salida `0`, salida generada en `backend/dist/`). |
| Pruebas automatizadas Vitest | `docker compose exec -T backend npm test` | **2 archivos, 7 pruebas aprobadas** (`tests/catalog.test.ts`: 6 pruebas; `tests/http.test.ts`: 1 prueba integral HTTP). |
| Compilación TypeScript y Vite frontend | `docker compose exec -T frontend npm run build` | Aprobado (`tsc -b && vite build`, 16 módulos transformados). |
| Verificación HTTP contra Prisma + PostgreSQL 18 | Solicitudes reales contra `http://127.0.0.1:3000` | `/health` HTTP 200; 5 categorías; 10 productos semilla; registro con código automático `BEB-003` (HTTP 201); edición cambiando a `Lácteos` manteniendo `BEB-003` (HTTP 200); desactivación y reactivación (`INACTIVO` / `ACTIVO`, HTTP 200); búsqueda por código; validaciones de precio inválido (HTTP 400), código de barras duplicado (HTTP 409) e ID inválido (HTTP 400). |
| Verificación de frontend + proxy Vite | Solicitudes contra `http://127.0.0.1:5173` | HTML HTTP 200 y `/api/categories` devolviendo 5 categorías. |
| Aislamiento de persistencia en memoria | `docker compose exec -T -e PERSISTENCE=memory backend node --input-type=module -e ...` | Producto creado en memoria con código `BEB-001` mientras el conteo en PostgreSQL permaneció intacto (`pgBefore: 11`, `pgAfter: 11`). |
| Integridad del esquema PostgreSQL del minimarket | Consulta `information_schema.tables` vía `psql` en servicio `db` | **30 `BASE TABLE`** y **4 `VIEW`** intactas. |

---

## 3. Guía breve para el video tutorial de demostración

Secuencia sugerida (3 a 5 minutos):

1. **Entorno y arquitectura (30 s):** mostrar `docker compose ps` con los servicios `db`, `backend` y `frontend`, y brevemente las carpetas `domain/`, `application/`, `infrastructure/` y `config/`.
2. **Listado y búsqueda (45 s):** abrir `http://localhost:5173`, mostrar las categorías y productos iniciales cargados desde PostgreSQL 18, filtrar por categoría/estado y buscar por nombre o código.
3. **Registro con código automático y validaciones (1 min):** pulsar *Nuevo producto*, intentar guardar vacío para mostrar las validaciones bajo cada campo y el resumen superior; completar un producto de prueba (mostrando enlace de imagen opcional, promoción opcional y la sección `4. Control de vencimiento` sin pedir fechas ni cantidades) y guardar para evidenciar el código asignado automáticamente.
4. **Edición con estabilidad de código (45 s):** editar el producto creado, cambiar su categoría y comprobar al guardar que el código interno asignado se mantiene inalterado.
5. **Desactivación, reactivación y vista móvil (45 s):** desactivar el producto (mostrando diálogo de confirmación), filtrar por *Inactivos*, reactivarlo y reducir el ancho del navegador o usar DevTools móvil para mostrar la vista en tarjetas.
6. **Pruebas y variabilidad Prisma/memoria (30 s):** mostrar en terminal `docker compose exec backend npm test` y explicar cómo `PERSISTENCE=memory` permite ejecutar el mismo `CatalogService` sin tocar PostgreSQL.
