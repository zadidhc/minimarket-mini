# Capa de Infraestructura (`infrastructure`)

Esta capa contiene los adaptadores técnicos que conectan el módulo `catalog` con el exterior.

- `http/`: adaptadores de entrada HTTP (controladores, rutas y validación de transporte para Express).
- `persistence/`: adaptadores de salida que implementan los puertos de repositorio, incluyendo la variabilidad entre **Prisma (PostgreSQL)** y el **repositorio en memoria**.
- Depende de `application` y `domain` para cumplir sus contratos sin filtrar detalles técnicos hacia el núcleo.
