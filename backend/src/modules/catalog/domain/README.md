# Capa de Dominio (`domain`)

Esta capa contiene el núcleo del negocio del módulo `catalog`.

- Define entidades, objetos de valor, invariantes y reglas de negocio del catálogo de productos.
- Es completamente **independiente de tecnologías**, frameworks HTTP, ORMs o bases de datos.
- No debe importar módulos de `application` ni de `infrastructure`.
