# AGENTS.md

## Purpose

This file defines the working rules for humans and AI-assisted development tools (like OpenCode) operating in this repository.

All changes must respect the project constitution located at:
`especificaciones/constitution.md`

---

## 1. Project Structure & Responsibilities

- `backend/`: FastAPI application code.
  - `app/main.py`: assembles the application.
  - `app/routers/`: HTTP routes, parameters, status codes.
  - `app/schemas/`: Pydantic request/response contracts.
  - `app/services/`: Application operations (business logic).
- `database/`: PostgreSQL scripts (`DROP`, `CREATE`, `INSERT`, `ALTER`).
  - Contains PL/pgSQL functions, triggers, and security setup (roles, GRANTs).
- `frontend/`: Jinja2 templates and static assets.
  - `templates/`: HTML files (Bootstrap + DataTables).
- `especificaciones/`: **LOCAL ONLY**. Contains SDD documents (`spec.md`, `plan.md`, `tasks.md`). Do not commit.
- `memory.md`: Project memory (root folder).

---

## 2. Stack & Architecture Rules

- **Stack**: FastAPI, Jinja2, Bootstrap, DataTables, WeasyPrint, PostgreSQL 16.
- **No Hexagonal Architecture**: Keep it simple (Routers -> Services -> SQL). Do not introduce Domain Layers, Repositories, or Unit of Work unless explicitly requested.
- **Data Types**: Latitude, longitude, and elevation MUST be `NUMERIC`. **DO NOT USE PostGIS**.
- **Integrity**: Explicit business rules MUST be implemented in the database (PL/pgSQL triggers). Do not duplicate this logic in Python.
- **Security**: The app connects using `rutas_app` (CRUD). `rutas_consulta` is for read-only. Never use `postgres` superuser.
- **Tables in UI**: Every table shown in the frontend MUST include pagination, search, and column ordering (DataTables).

---

## 3. Development Workflow (SDD + TDD)

**Flow**: Need → Spec → Plan → Tasks → Tests → Implementation → Verification → Update memory.

For each approved task:
1. Write tests (RED).
2. Implement minimal code (GREEN).
3. Run specific tests.
4. Fix errors (Max **3 attempts** per problem. If it fails 3 times, STOP and report).
5. Run full regression.
6. Review git diff.
7. Update `tasks.md` and `memory.md`.

**Crucial Rule**: Never weaken or delete a test just to get a GREEN result. If a test is wrong, justify the correction and preserve its original intent.

---

## 4. Test Execution

- Use `python -m pytest -v` (or `docker compose exec api python -m pytest -v` depending on the environment).
- **Security**: Never run destructive DB operations outside the test scope. Do not modify roles or DBs.
- The reference regression must always be GREEN before starting a new task.

---

## 5. Documentation & Git

- **Language**: Spanish.
- **Git allowed**: `git status`, `git diff`, `git log`.
- **Git requires authorization**: `commit`, `branch`, `merge`, `reset`.
- Update `memory.md` and `tasks.md` ONLY after a task is fully verified.

---

## 6. Final Report (After each task)

Provide a brief summary:
1. Implemented tasks.
2. Modified files.
3. Specific tests run and results.
4. Full regression results.
5. Fixed bugs.
6. Risks or pending decisions.

---

## 7. Do Not Modify

- `especificaciones/` (unless explicitly told to draft a new spec).
- Local artifacts (`__pycache__/`, `.env`, `venv/`).