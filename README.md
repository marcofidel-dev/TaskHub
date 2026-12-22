# TaskHub

Gestor de tareas personales con API REST en Spring Boot e interfaz en React. En desarrollo.

**Java 17 · Spring Boot 3.2 · PostgreSQL · React 19 · Vite · Tailwind CSS**

## Qué hace

- **Tareas:** crear, editar, completar y filtrar, con subtareas, categorías y etiquetas.
- **Tiempo:** registro de tiempo por tarea.
- **Analítica:** avance, productividad por categoría y tiempo dedicado, por rango de fechas.
- **Exportación:** CSV, Excel y calendario.
- **Interfaz:** español e inglés, y varios temas de color.

## Seguridad

- Contraseñas con BCrypt.
- JWT con token de acceso (15 minutos) y de renovación (7 días).
- Límite de peticiones por IP con Bucket4j.
- Validación de entradas y cabeceras de seguridad (CSP, HSTS).
- Protección contra inyección de fórmulas al exportar a CSV y Excel.
- Credenciales solo por variables de entorno.

## Estructura

```
backend/    API REST: controladores, servicios, repositorios y seguridad
frontend/   Interfaz en React
docker-compose.yml   PostgreSQL para desarrollo
```

## Cómo ejecutarlo en Ubuntu

Necesitas Java 17 o superior, Maven, Node.js 22 y Docker.

```bash
git clone https://github.com/marcofidel-dev/TaskHub.git
cd TaskHub
cp .env.example .env
```

Completa `.env` con una contraseña en `DB_PASSWORD` y una clave en `JWT_SECRET`. Para generar la clave en una sola línea:

```bash
openssl rand -base64 64 | tr -d '\n'
```

Base de datos y backend (http://localhost:8081):

```bash
docker compose up -d
cd backend
mvn spring-boot:run
```

Frontend, en otra terminal (http://localhost:5173):

```bash
cd frontend
npm install
npm run dev
```

## Pruebas

```bash
cd backend && mvn test
cd frontend && npm test
```

## Pendiente

- Mover la verificación del JWT de los controladores a un filtro de Spring Security.
- Reemplazar `ddl-auto=update` por migraciones con Flyway.

## Autor

Marco Fidel Chamarravi · [GitHub](https://github.com/marcofidel-dev) · [LinkedIn](https://www.linkedin.com/in/marco-fidel-dev)
