# Base de datos

Los scripts SQL se ejecutan **en orden**, del **01 al 08**, sin saltarse ninguno.
El orden respeta las dependencias entre objetos (primero tablas, luego funciones/triggers base, triggers de negocio, procedimientos almacenados, datos de prueba, vistas de reportes y finalmente seguridad lógica).

| Orden | Script | Qué contiene |
|-------|--------|--------------|
| 01 | `ddl.sql` | Creación de las 49 tablas, llaves primarias, foráneas, `CHECK`s y triggers base de subtipos. |
| 02 | `constraints.sql` | Restricciones adicionales (las restricciones principales están definidas inline en `ddl.sql`). |
| 03 | `functions.sql` | Funciones utilitarias, búsqueda RA 3D (`fn_anclajes_ra_cercanos`), funciones de reporte y triggers base. |
| 04 | `triggers.sql` | Automatización de reglas de negocio (Azael Charco: categorías mínimas, paradas/vías habilitadas y prórrogas). |
| 05 | `procedures.sql` | Extensión `pgcrypto`, procedimientos almacenados transaccionales y listados paginados/ordenables. |
| 06 | `seed_data.sql` | Datos de prueba realistas de Venezuela para las 49 tablas. |
| 07 | `reportes.sql` | Vistas para los 3 reportes y dashboard de KPIs. |
| 08 | `security_roles.sql` | Roles, cuentas de usuario, privilegios de sistema y privilegios sobre objetos (Azael Charco). |
