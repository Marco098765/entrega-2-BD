# Base de datos

Los scripts SQL se ejecutan **en orden**, del **01 al 08**, sin saltarse ninguno.
El orden respeta las dependencias entre objetos (primero se crean las tablas y
dominios, luego las restricciones, etc.).

| Orden | Script | Qué contiene |
|-------|--------|--------------|
| 01 | `ddl.sql` | Creación de tablas y dominios. |
| 02 | `constraints.sql` | Llaves primarias, foráneas y CHECKs. |
| 03 | `triggers.sql` | Automatización de reglas de negocio. |
| 04 | `procedures.sql` | Procedimientos almacenados. |
| 05 | `functions.sql` | Funciones. |
| 06 | `seed_data.sql` | Datos de prueba para todas las entidades. |
| 07 | `reportes.sql` | Vistas para los 3 reportes. |
| 08 | `security_roles.sql` | Roles, usuarios y privilegios. |
