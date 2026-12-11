# Minimarket Mini — CRUD de Productos

Miniproducto de Investigación Formativa correspondiente a la **Unidad IV** del curso **Diseño Detallado de Software**. El proyecto implementa un CRUD de productos para un sistema de minimarket aplicando una arquitectura de **monolito modular con arquitectura hexagonal**.

> **Estado actual:** Etapa **E0 (Inicialización del proyecto)**. Estructura base, documentación inicial y repositorio Git preparados. No incluye todavía código fuente de aplicación, dependencias ni configuración de contenedores.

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

## Instalación *(Pendiente)*

> Pendiente de configuración en las siguientes etapas (creación de `compose.yaml`, `Dockerfile` e inicialización de proyectos `backend/` y `frontend/` dentro de contenedores).

## Ejecución *(Pendiente)*

> Pendiente de implementación. Se documentarán aquí los comandos de `docker compose` para levantar el entorno completo de desarrollo y acceder al frontend, API y base de datos.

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
