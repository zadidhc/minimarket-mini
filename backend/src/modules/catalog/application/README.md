# Capa de Aplicación (`application`)

Esta capa orquesta las operaciones del módulo `catalog` mediante casos de uso.

- `use-cases/`: implementación de los flujos de aplicación (operaciones CRUD y coordinación de reglas).
- `ports/`: contratos e interfaces (puertos de entrada y salida, como repositorios) que serán implementados por la infraestructura.
- **Depende únicamente del dominio (`domain`)** y no conoce detalles de Express, Prisma ni de almacenamiento concreto.

## Nota de diseño para etapas CRUD posteriores
- En el caso de uso de registro de productos, el código comercial (`code`) se generará automáticamente en el backend con formato correlativo por prefijo de categoría (`ABA`, `BEB`, `LAC`, `SNK`, `LIM`), protegiendo la unicidad frente a registros concurrentes.
- El código asignado permanecerá inmutable aunque posteriormente se actualice la categoría del producto. Ver [diseno-pantallas-productos.md](../../../../../docs/diseno/diseno-pantallas-productos.md).
