# Diseño de Pantallas y Decisiones Funcionales — Catálogo de Productos

> **Estado:** Documento de diseño vigente para etapas posteriores de implementación (no implementado todavía; no altera el Esquema de datos ni el seed de la etapa D1).

## 1. Decisión funcional: Generación automática del código interno (`code`)

### 1.1 Formato y prefijos
El código interno de cada producto se genera automáticamente en el backend siguiendo el formato `<PREFIJO>-<NNN>` (correlativo numérico de al menos 3 dígitos con relleno de ceros a la izquierda), conservando la convención establecida en el seed inicial:

| Prefijo | Categoría | Ejemplo |
| --- | --- | --- |
| `ABA` | Abarrotes | `ABA-001` |
| `BEB` | Bebidas | `BEB-001` |
| `LAC` | Lácteos | `LAC-001` |
| `SNK` | Snacks y Dulces | `SNK-001` |
| `LIM` | Limpieza y Hogar | `LIM-001` |

Para categorías adicionales que puedan existir en el futuro, el prefijo se derivará de forma determinista (por ejemplo, primeras 3 letras alfabéticas en mayúsculas sin tildes del nombre de la categoría, salvo mapeo explícito) sin requerir nuevas columnas o tablas en PostgreSQL.

### 1.2 Reglas de negocio
1. **Generación en backend al registrar:** Al crear un producto, el backend determina el prefijo correspondiente a su categoría, consulta los códigos existentes dentro de ese prefijo y asigna el siguiente correlativo único disponible.
2. **Inmutabilidad ante cambio de categoría:** Una vez asignado, el código interno del producto **permanece estable** aunque posteriormente se edite el producto y se cambie su categoría.
3. **Prevención de duplicados bajo concurrencia:**
   - El esquema PostgreSQL del minimarket ya garantiza unicidad mediante la restricción `UNIQUE (code)` (`products_code_key`), sin necesidad de modificar el esquema.
   - En la implementación con PostgreSQL/Prisma, la asignación y persistencia deberá protegerse contra carreras concurrentes (mediante bloqueo transaccional/advisory lock por prefijo o reintento controlado ante conflicto de unicidad recalcando el siguiente correlativo disponible).
   - En el repositorio en memoria, la generación y registro del siguiente correlativo deberá ser atómica dentro del adaptador para permitir pruebas unitarias y de concurrencia deterministas.
4. **Respeto a la arquitectura hexagonal:**
   - La política de formato e inmutabilidad del código vive en el núcleo (`domain` / `application`).
   - Los detalles de persistencia y control de concurrencia se resuelven detrás de los puertos de repositorio (`application/ports/`), funcionando de forma equivalente tanto con Prisma como con el repositorio en memoria.

---

## 2. Diseño de pantallas — Gestión de Productos

### 2.1 Listado de productos
- Muestra la columna **Código** (`code`) en solo lectura como identificador visible del producto junto con nombre, categoría, unidad de medida, precio de venta, precio promocional (si aplica) y estado (`ACTIVO` / `INACTIVO`).
- Permite buscar o filtrar productos por código interno, código de barras o nombre.

### 2.2 Pantalla / Modal de registro de producto (Crear)
- **Campo Código interno:**
  - **No es editable ni ingresado manualmente por el usuario.**
  - Se muestra un indicador informativo de solo lectura (por ejemplo: *"Código interno: Se generará automáticamente al guardar según la categoría seleccionada"*).
- **Campos editables:** Categoría, código de barras (opcional), nombre, descripción, unidad de medida, precio de venta, promoción opcional (precio promocional, fecha inicio, fecha fin), URL de imagen, control de vencimiento, afectación IGV predeterminada y estado.
- **Resultado al guardar:** Al confirmarse el registro, la interfaz muestra el código generado por el backend (por ejemplo, `BEB-003`) en la notificación de confirmación y en la fila correspondiente del listado.

### 2.3 Pantalla / Modal de edición de producto (Actualizar)
- **Campo Código interno:**
  - Se muestra visible en modo **solo lectura** (`disabled` / texto informativo), impidiendo su edición manual.
  - Incluye una nota aclaratoria breve si se cambia de categoría: el código interno asignado originalmente no cambia.
- **Campos editables:** Los mismos atributos funcionales del producto (incluida la categoría), preservando intacto el `code` original.

---

## 3. Consideraciones para los casos de uso (etapas posteriores)

- **Caso de uso de registro (`CreateProduct`):**
  - El contrato de entrada no solicita `code` al cliente.
  - Valida la existencia de la categoría, resuelve el prefijo, coordina con el puerto de repositorio la obtención/reserva del siguiente correlativo único bajo concurrencia y persiste el producto con su código generado.
- **Caso de uso de actualización (`UpdateProduct`):**
  - Preserva siempre el `code` asignado originalmente, incluso cuando `categoryId` sea modificado.
- **Pruebas previstas (Vitest):**
  - Generación correlativa por prefijo considerando registros existentes (como los del seed).
  - Estabilidad del código al cambiar la categoría en actualización.
  - Ausencia de duplicados ante registros concurrentes simulados sobre el repositorio en memoria y pruebas de integración con Prisma.
