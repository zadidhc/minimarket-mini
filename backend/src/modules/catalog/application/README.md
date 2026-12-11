# Capa de Aplicación (`application`)

Esta capa orquesta las operaciones del módulo `catalog` mediante casos de uso.

- `use-cases/`: implementación de los flujos de aplicación (operaciones CRUD y coordinación de reglas).
- `ports/`: contratos e interfaces (puertos de entrada y salida, como repositorios) que serán implementados por la infraestructura.
- **Depende únicamente del dominio (`domain`)** y no conoce detalles de Express, Prisma ni de almacenamiento concreto.
