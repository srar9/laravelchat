# 💬 Laravel Chat — Apple-style minimalista

Aplicación de chat en tiempo real construida con **Laravel 11 + PostgreSQL**, lista para desplegar en **Railway**. Incluye chats privados (1:1) y grupales, con una interfaz limpia inspirada en iMessage / Apple Messages.

![Tech](https://img.shields.io/badge/Laravel-11-red) ![Tech](https://img.shields.io/badge/PostgreSQL-15-blue) ![Tech](https://img.shields.io/badge/Tailwind-3-38BDF8) ![Tech](https://img.shields.io/badge/Deploy-Railway-purple)

---

## ✨ Características

- ✅ **Chats privados** (1:1) — se buscan por nombre, usuario o email
- ✅ **Chats grupales** — con nombre, descripción, roles (owner/admin/member) y gestión de miembros
- ✅ **Mensajería en tiempo real** vía polling AJAX (3 s en conversación activa, 5 s en lista) — sin servicios externos
- ✅ **UI estilo Apple** — SF Pro / Inter, glass header, burbujas iMessage, animaciones suaves, modo oscuro automático
- ✅ **Avatares de color** automáticos (iniciales sobre fondo de color)
- ✅ **Conteo de no leídos** por chat
- ✅ **Mensajes del sistema** (creación de grupo, nuevo miembro, salida, etc.)
- ✅ **Auth**: registro, login (email o usuario), logout, sesión persistente
- ✅ **Soft deletes** en mensajes y chats
- ✅ **Policies** para control de permisos (editar/eliminar grupos, eliminar mensajes propios)
- ✅ **Seeders** con datos de demostración para probar de inmediato

---

## 📦 Stack técnico

| Capa | Tecnología |
|------|------------|
| Backend | Laravel 11 (PHP 8.3) |
| DB | PostgreSQL 13+ |
| Frontend | Blade + Alpine.js + Tailwind CSS |
| Build | Vite 5 |
| Realtime | Polling AJAX (sin WebSockets ni Pusher) |
| Deploy | Docker + Railway |

---

## 🗂 Estructura del proyecto

```
laravel-chat/
├── app/
│   ├── Http/Controllers/
│   │   ├── Auth/AuthController.php      # Login, registro, logout
│   │   ├── ChatController.php           # CRUD de chats y miembros
│   │   └── MessageController.php        # Envío, polling y borrado
│   ├── Models/
│   │   ├── User.php
│   │   ├── Chat.php                     # private | group
│   │   ├── ChatParticipant.php          # pivot con role + last_read_at
│   │   └── Message.php                  # text | system
│   ├── Policies/                        # ChatPolicy, MessagePolicy
│   └── Services/ChatService.php         # Lógica de negocio (findOrCreate, createGroup)
├── database/
│   ├── migrations/                      # 5 migraciones
│   ├── seeders/DatabaseSeeder.php       # Crea usuario demo + 4 chats privados + 2 grupos
│   └── factories/                       # UserFactory, ChatFactory, MessageFactory
├── resources/
│   ├── css/app.css                      # Sistema de diseño Apple (colores, botones, burbujas)
│   ├── js/app.js                        # Alpine: chatConversation, chatList, userSearch
│   └── views/
│       ├── app.blade.php                # Layout base
│       ├── auth/{login,register}.blade.php
│       └── chats/{index,show,create}.blade.php
├── routes/{web,api,console}.php
├── Dockerfile                           # Multi-stage: Node build + PHP-FPM + Nginx + Supervisor
├── railway.json                         # Config de Railway
├── nixpacks.toml                        # Alternativa sin Dockerfile
└── Procfile
```

---

## 🚀 Despliegue en Railway (5 minutos)

### Opción A — Deploy con un clic (recomendado)

1. Sube este proyecto a un repo de GitHub (público o privado).
2. Ve a [railway.app](https://railway.app) y crea una cuenta (o entra con GitHub).
3. Click en **"New Project"** → **"Deploy from GitHub repo"** → elige tu repo.
4. Railway detectará automáticamente el `Dockerfile` y empezará el build.
5. Antes de que termine, **añade PostgreSQL**:
   - En el panel del proyecto, click en **"+" (New)** → **"Database"** → **"Add PostgreSQL"**.
6. Conecta la base de datos a tu app:
   - Ve a tu servicio de Laravel → pestaña **"Variables"** → click en **"Add Variable Reference"**.
   - Crea esta variable:
     ```
     DATABASE_URL = ${Postgres.DATABASE_URL}
     ```
   - (Railway sustituirá automáticamente por la URL real de tu instancia de Postgres.)
7. Define las variables de entorno adicionales:
   ```
   APP_NAME=LaravelChat
   APP_KEY=base64:xxxxxxxxxxxx         # Genera una con: php artisan key:generate --show
   APP_ENV=production
   APP_DEBUG=false
   APP_URL=https://TU-DOMINIO.up.railway.app
   ```
8. Genera el dominio público: pestaña **"Settings"** → **"Networking"** → **"Generate Domain"**.
9. Railway reiniciará el servicio. El `entrypoint.sh` ejecutará automáticamente:
   - `php artisan migrate --force` (crea tablas)
   - `php artisan config:cache`, `route:cache`, `view:cache` (optimiza)
   - Inicia `php-fpm` + `nginx` con Supervisor

¡Listo! Abre tu dominio `https://TU-DOMINIO.up.railway.app` y verás la pantalla de login.

### Credenciales de prueba (después del seed)

Si quieres datos de demo, ejecuta el seeder una vez vía la CLI de Railway:

```bash
# En Railway: click en tu servicio → Settings → pestaña "Command" → habilitar "Railway CLI"
# O bien desde terminal con la CLI instalada:
railway run php artisan migrate:fresh --seed
```

Usuario demo: `demo@example.com` · Contraseña: `password`

---

### Opción B — Deploy local con Docker

```bash
# 1. Construye la imagen
docker build -t laravel-chat .

# 2. Levanta Postgres con Docker
docker run -d --name chat-db \
  -e POSTGRES_DB=laravel_chat \
  -e POSTGRES_USER=postgres \
  -e POSTGRES_PASSWORD=secret \
  -p 5432:5432 \
  postgres:15-alpine

# 3. Levanta la app
docker run -d --name chat-app \
  --link chat-db:db \
  -e DATABASE_URL=postgres://postgres:secret@db:5432/laravel_chat \
  -e APP_KEY=base64:AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA= \
  -e APP_ENV=local \
  -e APP_DEBUG=true \
  -p 8080:8080 \
  laravel-chat

# 4. Abre http://localhost:8080
```

---

## 🛠 Desarrollo local (sin Docker)

Requisitos:
- PHP 8.2+
- Composer 2
- PostgreSQL 13+ (o Docker para levantarlo)
- Node 20+ y npm

```bash
# 1. Instala dependencias
composer install
npm install

# 2. Configura el entorno
cp .env.example .env
php artisan key:generate

# Edita .env con tus credenciales de Postgres:
# DB_CONNECTION=pgsql
# DB_HOST=127.0.0.1
# DB_PORT=5432
# DB_DATABASE=laravel_chat
# DB_USERNAME=postgres
# DB_PASSWORD=tu_password

# 3. Migra y seedea
createdb laravel_chat      # si no existe
php artisan migrate:fresh --seed

# 4. Compila assets en modo dev (en una terminal)
npm run dev

# 5. Levanta el servidor (en otra terminal)
php artisan serve

# 6. Abre http://localhost:8000
# Login demo: demo@example.com / password
```

---

## 🧱 Modelo de datos

```
users
├─ id, name, username, email, password
├─ avatar_color, bio
└─ timestamps, email_verified_at

chats
├─ id
├─ name (nullable para privados)
├─ description (nullable)
├─ type: private | group
├─ created_by → users.id
├─ avatar_color
├─ last_message_at (indexado)
└─ timestamps, soft deletes

chat_participants (pivot)
├─ chat_id, user_id (unique compuesto)
├─ role: member | admin | owner
├─ joined_at, last_read_at
└─ timestamps

messages
├─ id
├─ chat_id, user_id
├─ body (text)
├─ type: text | system
├─ edited_at
├─ timestamps, soft deletes
└─ index (chat_id, created_at)
```

---

## 🎨 Sistema de diseño

Paleta inspirada en colores del sistema de macOS/iOS:

| Uso | Color |
|-----|-------|
| Acento (botones, links) | `#0A84FF` |
| Verde | `#30D158` |
| Rojo (eliminar) | `#FF3B30` |
| Fondo principal | `#FFFFFF` |
| Fondo secundario | `#F5F5F7` |
| Separadores | `#E5E5EA` |
| Texto | `#1D1D1F` |
| Texto secundario | `#6E6E73` |

Soporte automático a modo oscuro (`prefers-color-scheme: dark`) sin JS extra.

---

## ⚡ Cómo funciona el real-time

No usamos WebSockets ni Pusher para mantener el despliegue simple y gratuito:

- **Conversación activa**: cada 3 s el frontend llama a `GET /chats/{id}/messages/poll?since_id=N` y recibe solo los mensajes nuevos.
- **Lista de chats**: cada 5 s llama a `GET /api/chats/poll` y refresca último mensaje + no leídos.
- Los badges de no leído se calculan comparando `messages.created_at` con `chat_participants.last_read_at` (que se actualiza al abrir o polled un chat).

Para escalar a miles de usuarios concurrentes, basta con:
1. Cambiar `BROADCAST_CONNECTION=log` a `reverb` e instalar Laravel Reverb (WebSocket server open-source).
2. Suscribir el frontend a canales privados vía Laravel Echo.
3. Mover el polling a WebSockets (sin tocar la lógica de negocio).

---

## 🔒 Seguridad

- CSRF token en todos los formularios y llamadas AJAX
- Auth basada en sesión (cookie) con `remember_token`
- **Policies** para autorización:
  - Solo participantes de un chat pueden verlo y enviar mensajes
  - Solo admins/owners pueden añadir/eliminar miembros en grupos
  - Solo el creador puede eliminar el chat
  - Solo el autor puede borrar sus propios mensajes
- Soft deletes en mensajes y chats
- Validación estricta en todos los endpoints (max 5000 chars por mensaje, username con regex, etc.)
- Headers de seguridad en Nginx (X-Frame-Options, X-Content-Type-Options, etc.)

---

## 🧪 Tests

```bash
php artisan test
```

(Incluye phpunit configurado pero sin tests por defecto. Agrega en `tests/Feature/`.)

---

## 📝 Roadmap sugerido

- [ ] Notificaciones por email al recibir mensajes en chats inactivos
- [ ] Subida de archivos / imágenes en mensajes
- [ ] Indicador "escribiendo…" vía Laravel Reverb
- [ ] Mensajes reaccionables (emojis)
- [ ] Búsqueda global de mensajes
- [ ] Última conexión / "en línea"
- [ ] API REST autenticada con Sanctum para app móvil

---

## 📄 Licencia

MIT — Úsalo libremente.
