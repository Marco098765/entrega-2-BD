# Rutas Turísticas - Sistema de Gestión

Sistema de gestión de rutas turísticas construido con FastAPI, PostgreSQL, Jinja2, Bootstrap y DataTables.

## Inicio Rápido

### Prerrequisitos
- Docker y Docker Compose instalados
- Puerto 8000, 8080 y 5432 disponibles

### Levantar la aplicación

```bash
docker compose up --build
```

Esto levantará tres servicios:
- **api** (FastAPI): http://localhost:8000
- **db** (PostgreSQL 16): puerto 5432
- **adminer** (Adminer): http://localhost:8080


### inicializar base de datos

# Ejecutar los scripts en el orden correcto
docker compose exec -T db psql -U rutas_user -d rutas_venezuela < database/ddl.sql
docker compose exec -T db psql -U rutas_user -d rutas_venezuela < database/constraints.sql
docker compose exec -T db psql -U rutas_user -d rutas_venezuela < database/functions.sql
docker compose exec -T db psql -U rutas_user -d rutas_venezuela < database/triggers.sql
docker compose exec -T db psql -U rutas_user -d rutas_venezuela < database/security_roles.sql
docker compose exec -T db psql -U rutas_user -d rutas_venezuela < database/seed_data.sql


### URLs de acceso

| Servicio | URL | Credenciales |
|----------|-----|--------------|
| **Aplicación Web** | http://localhost:8000 | - |
| **Documentación Swagger** | http://localhost:8000/docs | - |
| **ReDoc** | http://localhost:8000/redoc | - |
| **Adminer (DB Admin)** | http://localhost:8080 | Sistema: PostgreSQL<br>Servidor: db<br>Usuario: rutas_user<br>Contraseña: rutas_password<br>Base de datos: rutas_venezuela |

##  Ejecutar Tests

```bash
# Todos los tests
docker compose exec api python -m pytest -v

# Tests específicos
docker compose exec api python -m pytest tests/test_rutas.py -v

# Con coverage
docker compose exec api python -m pytest --cov=app -v
```

##  Estructura del Proyecto

```
.
├── backend/
│   ├── app/
│   │   ├── main.py              # Punto de entrada FastAPI
│   │   ├── routers/             # Endpoints HTTP
│   │   ├── schemas/             # Modelos Pydantic (request/response)
│   │   └── services/            # Lógica de negocio
│   ├── Dockerfile
│   └── requirements.txt
├── database/
│   ├── ddl.sql                  # Esquema completo (tablas, índices)
│   ├── constraints.sql          # Constraints CHECK, FK, UNIQUE
│   ├── functions.sql            # Funciones PL/pgSQL
│   ├── triggers.sql             # Triggers de integridad y gamificación
│   ├── procedures.sql           # Procedimientos almacenados (sp_*)
│   ├── views.sql                # Vistas materializadas/regulares
│   ├── reportes.sql             # Consultas de reporting
│   ├── security_roles.sql       # Roles, grants, RLS
│   └── seed_data.sql            # Datos de prueba masivos (5E, 10M, 15P, 20H, 10P, 5R, 3G, 3C, 2I, 5V + más)
├── frontend/
│   ├── templates/               # Jinja2 + Bootstrap + DataTables
│   └── static/                  # CSS, JS, imágenes
├── docker-compose.yml
└── README.md
```

##  Base de Datos

### Roles de Seguridad
- **rutas_owner**: DDL + DML completo (dueño del esquema)
- **rutas_app**: Backend/API (usa SET ROLE a roles funcionales para RLS)
- **rutas_admin**: Operador BD (BYPASSRLS, login)
- **rutas_reporte**: Solo lectura de vistas de reporte (BI, login)
- **rutas_visitante/guia/comercio/institucion**: Roles funcionales (NOLOGIN, SET ROLE desde la app)

### Datos de Prueba (seed_data.sql)
El seed incluye datos realistas:
- **5 Estados** (Distrito Capital, Miranda, Aragua, Carabobo, La Guaira)
- **10 Municipios** (Libertador, Chacao, Baruta, Sucre, Girardot, Mario Briceño Iragorry, Valencia, Naguanagua, Vargas, Carlos Soublette)
- **15 Parroquias**
- **20 Hitos** (naturales, culturales, históricos, religiosos, gastronómicos, recreativos)
- **10 Paradas** (con coordenadas NUMERIC, elevación, accesibilidad; metro, bus, teleférico)
- **5 Rutas** (4 fijas + 1 dinámica; dificultad fácil/moderado/difícil)
- **3 Guías Turísticos** (certificados, idiomas, especialidades: historia, ecoturismo, ornitología)
- **3 Comercios** (restaurantes, café, posada)
- **2 Instituciones** (Alcaldía, Gobernación)
- **5 Visitantes** (perfiles diversos: 3 cédula VE, 2 pasaporte; 3 español, 1 inglés)
- **Incidencias, Evaluaciones, Experiencias, Credenciales, Gamificación** (XP, insignias, niveles)

> **Nota**: Contraseña de todos los usuarios de prueba: `pass1234`

> **Nota**: Los actores (guías, comercios, instituciones, visitantes) se registran vía procedimientos `sp_registrar_*` para respetar triggers de integridad (P1, P1b).

### Coordenadas
- Latitud, Longitud, Elevación: tipo `NUMERIC` (sin PostGIS)

##  Desarrollo

### Variables de Entorno (.env)
```env
# Application
APP_ENV=development


# Database
POSTGRES_USER=rutas_user
POSTGRES_PASSWORD=rutas_password
POSTGRES_DB=rutas_venezuela
DATABASE_URL=postgresql://${POSTGRES_USER}:${POSTGRES_PASSWORD}@db:5432/${POSTGRES_DB}
TEST_DATABASE_URL=postgresql://${POSTGRES_USER}:${POSTGRES_PASSWORD}@db:5432/rutas_venezuela_test

# Security
JWT_SECRET_KEY=tu-clave-secreta-super-segura
```

### Migraciones / Cambios en BD
1. Modifica los archivos SQL en `database/` (orden: ddl → constraints → functions → triggers → procedures → views → security_roles → seed_data)
2. Reinicia contenedores: `docker compose down -v && docker compose up --build`

##  Despliegue Producción

1. Cambia `SECRET_KEY` y contraseñas en `.env`
2. Usa `docker compose -f docker-compose.yml`
3. Configura proxy reverso (nginx/Traefik) con TLS
4. Habilita backups automáticos de PostgreSQL

