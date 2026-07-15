# 🚀 Guía de despliegue en otros servidores

Tu app está conectada a PostgreSQL en Railway (DB externa). Aquí tienes las instrucciones para desplegar la app Laravel en cualquier otro proveedor o VPS.

> 🔗 **Tu DB de Railway**: `postgresql://postgres:***@tokaido.proxy.rlwy.net:33896/railway`
>
> Las credenciales están guardadas en `.env` (no las subas a Git).

---

## 🌍 Índice

- [Opción 1 — Render](#opción-1--render-recomendada-para-paas)
- [Opción 2 — Fly.io](#opción-2--flyio)
- [Opción 3 — VPS con Docker (DigitalOcean, Hetzner, Linode, AWS EC2)](#opción-3--vps-con-docker)
- [Opción 4 — VPS sin Docker (PHP + Nginx manual)](#opción-4--vps-sin-docker-php--nginx-manual)
- [Opción 5 — Local con docker-compose](#opción-5--local-con-docker-compose)
- [Variables de entorno](#-variables-de-entorno)
- [Verificar la conexión](#-verificar-la-conexión)

---

## Opción 1 — Render (recomendada para PaaS)

Render es muy similar a Railway pero con un free tier generoso.

1. Sube tu código a GitHub (sin el `.env`).
2. Entra a [render.com](https://render.com) → **New +** → **Web Service**.
3. Conecta tu repo de GitHub.
4. Configura:
   - **Name**: `laravel-chat`
   - **Runtime**: `Docker` (Render detecta el Dockerfile automáticamente)
   - **Region**: la más cercana a tus usuarios
   - **Instance Type**: Free o Starter ($7/mes, sin sleep)
5. En **Environment Variables**, añade:

   | Key | Value |
   |-----|-------|
   | `DATABASE_URL` | `postgresql://postgres:AZMdXDZBRHaGdasVQGOwXLPKICDvupDB@tokaido.proxy.rlwy.net:33896/railway` |
   | `APP_KEY` | `base64:uBpNtG+T9XzVy0Ncmq2PbAKgfwgpNVlkf31xupph4iI=` |
   | `APP_ENV` | `production` |
   | `APP_DEBUG` | `false` |
   | `APP_URL` | `https://TU-APP.onrender.com` (Render te dará la URL) |
   | `RUN_SEEDER` | `true` (solo la primera vez, después cámbialo a `false`) |

6. Click **Create Web Service**. Render hará build y deploy automáticamente.
7. Cuando termine, abre la URL pública. ¡Listo!

**Notas:**
- El `entrypoint.sh` escuchará en el puerto que Render asigne automáticamente (variable `PORT`).
- Render reinicia el servicio cada vez que haces push a `main`.

---

## Opción 2 — Fly.io

Fly.io despliega apps como micro-VMs globales.

1. Instala la CLI: `curl -L https://fly.io/install.sh | sh`
2. Haz login: `fly auth login`
3. Desde la carpeta del proyecto, lanza la app:

   ```bash
   fly launch --no-deploy
   ```

   Fly detectará el Dockerfile. Responde:
   - App name: `laravel-chat`
   - Region: la más cercana
   - Postgres: **No** (ya tienes uno en Railway)

4. Edita el archivo `fly.toml` generado y asegúrate de tener:

   ```toml
   [http_service]
     internal_port = 8080
     force_https = true
     auto_stop_machines = true
     auto_start_machines = true

   [[http_service.checks]]
     interval = "30s"
     timeout = "5s"
     grace_period = "60s"
     method = "GET"
     path = "/up"
   ```

5. Setea los secrets:

   ```bash
   fly secrets set DATABASE_URL="postgresql://postgres:AZMdXDZBRHaGdasVQGOwXLPKICDvupDB@tokaido.proxy.rlwy.net:33896/railway"
   fly secrets set APP_KEY="base64:uBpNtG+T9XzVy0Ncmq2PbAKgfwgpNVlkf31xupph4iI="
   fly secrets set APP_ENV="production"
   fly secrets set APP_DEBUG="false"
   fly secrets set RUN_SEEDER="true"   # solo la primera vez
   ```

6. Deploya:

   ```bash
   fly deploy
   ```

7. Abre la app:

   ```bash
   fly open
   ```

---

## Opción 3 — VPS con Docker

Para DigitalOcean Droplet, Hetzner Cloud, Linode, AWS EC2, etc.

### 1. Preparar el VPS

```bash
# Conéctate por SSH a tu VPS
ssh root@TU-VPS-IP

# Instala Docker
curl -fsSL https://get.docker.com | sh
systemctl enable docker
systemctl start docker

# Crea usuario no-root (opcional pero recomendado)
adduser laravel
usermod -aG docker laravel
```

### 2. Subir el código al VPS

```bash
# Desde tu computadora, copia el proyecto al VPS
scp -r laravel-chat/ laravel@TU-VPS-IP:/home/laravel/

# O bien, clona desde GitHub
ssh laravel@TU-VPS-IP
git clone https://github.com/TU_USUARIO/laravel-chat.git
cd laravel-chat
```

### 3. Configurar el `.env`

En el VPS, edita el `.env` con tu conexión a Railway:

```bash
cp .env.example .env
nano .env
```

Asegúrate de tener:

```env
DATABASE_URL=postgresql://postgres:AZMdXDZBRHaGdasVQGOwXLPKICDvupDB@tokaido.proxy.rlwy.net:33896/railway
APP_KEY=base64:uBpNtG+T9XzVy0Ncmq2PbAKgfwgpNVlkf31xupph4iI=
APP_ENV=production
APP_DEBUG=false
APP_URL=https://tu-dominio.com
RUN_SEEDER=true   # solo la primera vez
```

### 4. Levantar con docker-compose

```bash
docker compose up -d --build
```

Verifica que esté corriendo:

```bash
docker compose ps
docker compose logs -f app
```

### 5. Reverse proxy con dominio + HTTPS (opcional)

Para servirlo en `https://tu-dominio.com`, usa **Caddy** (lo más fácil):

```bash
# Crea un Caddyfile
cat > Caddyfile <<EOF
tu-dominio.com {
    reverse_proxy localhost:8080
}
EOF

# Levanta Caddy con Docker
docker run -d --name caddy \
  --restart unless-stopped \
  -p 80:80 -p 443:443 \
  -v $(pwd)/Caddyfile:/etc/caddy/Caddyfile \
  -v caddy_data:/data \
  caddy:latest
```

Caddy generará automáticamente el certificado HTTPS con Let's Encrypt.

### 6. Comandos útiles

```bash
# Ver logs en tiempo real
docker compose logs -f

# Reiniciar
docker compose restart

# Parar
docker compose down

# Actualizar código (después de git pull)
git pull
docker compose up -d --build

# Ejecutar migrate manualmente
docker compose exec app php artisan migrate --force

# Sembrar datos demo
docker compose exec app php artisan db:seed --force

# Entrar al contenedor
docker compose exec app bash
```

---

## Opción 4 — VPS sin Docker (PHP + Nginx manual)

Para VPS económicos sin Docker.

### 1. Instalar dependencias en Ubuntu/Debian

```bash
apt update
apt install -y nginx php8.3-fpm php8.3-pgsql php8.3-mbstring php8.3-xml \
    php8.3-curl php8.3-zip php8.3-gd php8.3-bcmath php8.3-intl \
    php8.3-opcache php8.3-redis composer git unzip

# Node.js 20 para compilar assets
curl -fsSL https://deb.nodesource.com/setup_20.x | bash -
apt install -y nodejs
```

### 2. Clonar y configurar

```bash
cd /var/www
git clone https://github.com/TU_USUARIO/laravel-chat.git
cd laravel-chat

# Instalar dependencias
composer install --no-dev --optimize-autoloader
npm install && npm run build

# Configurar .env
cp .env.example .env
nano .env  # edita con tu DATABASE_URL, APP_KEY, APP_URL, etc.

# Permisos
chown -R www-data:www-data /var/www/laravel-chat
chmod -R 775 storage bootstrap/cache

# Generar key, migrar y cachear
php artisan key:generate
php artisan migrate --force
php artisan db:seed --force      # solo la primera vez
php artisan config:cache
php artisan route:cache
php artisan view:cache
php artisan storage:link
```

### 3. Configurar Nginx

```bash
cat > /etc/nginx/sites-available/laravel-chat <<'EOF'
server {
    listen 80;
    server_name tu-dominio.com;
    root /var/www/laravel-chat/public;
    index index.php;

    client_max_body_size 20M;

    add_header X-Frame-Options "SAMEORIGIN" always;
    add_header X-Content-Type-Options "nosniff" always;

    location / {
        try_files $uri $uri/ /index.php?$query_string;
    }

    location ~* \.(css|js|jpg|jpeg|png|gif|ico|woff|woff2|ttf|svg)$ {
        expires 1y;
        add_header Cache-Control "public, immutable";
        try_files $uri /index.php?$query_string;
    }

    location ~ \.php$ {
        fastcgi_pass unix:/run/php/php8.3-fpm.sock;
        fastcgi_param SCRIPT_FILENAME $realpath_root$fastcgi_script_name;
        include fastcgi_params;
    }

    location ~ /\.(?!well-known).* { deny all; }
}
EOF

ln -s /etc/nginx/sites-available/laravel-chat /etc/nginx/sites-enabled/
rm /etc/nginx/sites-enabled/default
nginx -t && systemctl reload nginx
```

### 4. HTTPS con Certbot

```bash
apt install -y certbot python3-certbot-nginx
certbot --nginx -d tu-dominio.com
```

---

## Opción 5 — Local con docker-compose

La forma más rápida de probar localmente:

```bash
cd laravel-chat

# Verifica la conexión a la DB de Railway
./verify-db.sh

# Levanta la app
docker compose up --build

# En otra terminal: siembra datos demo (solo la primera vez)
docker compose exec app php artisan db:seed --force
```

Abre: **http://localhost:8080**
Login demo: `demo@example.com` / `password`

---

## 🔐 Variables de entorno

Mínimas para producción:

| Variable | Valor | Notas |
|----------|-------|-------|
| `DATABASE_URL` | `postgresql://postgres:***@tokaido.proxy.rlwy.net:33896/railway` | **Obligatoria** |
| `APP_KEY` | `base64:uBpNtG+T9XzVy0Ncmq2PbAKgfwgpNVlkf31xupph4iI=` | Ya está en tu `.env` |
| `APP_ENV` | `production` | |
| `APP_DEBUG` | `false` | IMPORTANTE en producción |
| `APP_URL` | `https://tu-dominio.com` | URL pública real |
| `RUN_SEEDER` | `true` (1ra vez) → `false` | Solo sembrar una vez |

Opcionales:

| Variable | Default | Notas |
|----------|---------|-------|
| `SESSION_DRIVER` | `database` | Recomendado para producción |
| `CACHE_STORE` | `database` | |
| `QUEUE_CONNECTION` | `database` | |
| `LOG_CHANNEL` | `stderr` | Para que Docker/PaaS capture logs |

---

## ✅ Verificar la conexión

Antes de deployar, prueba que tu DB de Railway sea alcanzable:

```bash
# Con PHP instalado localmente
./verify-db.sh

# O con docker (sin instalar PHP)
docker run --rm -v $(pwd)/verify-db.sh:/verify-db.sh \
    -e DATABASE_URL="postgresql://postgres:AZMdXDZBRHaGdasVQGOwXLPKICDvupDB@tokaido.proxy.rlwy.net:33896/railway" \
    php:8.3-cli-alpine sh -c "apk add --no-cache postgresql-libs && php /verify-db.sh"
```

Si todo está bien, verás:

```
✅ Conexión exitosa!
   Host:     tokaido.proxy.rlwy.net:33896
   DB:       railway
   Usuario:  postgres
   Versión:  PostgreSQL 15.x on x86_64-pc-linux-gnu...
   Tablas en schema public: 0   (vacío hasta que corras migrate)
```

---

## 🔄 Actualizaciones posteriores

Cuando hagas cambios al código:

```bash
# VPS con Docker
git pull
docker compose up -d --build

# Render / Fly.io / PaaS
git push  # el deploy es automático

# Si agregaste migraciones:
docker compose exec app php artisan migrate --force
php artisan config:cache && php artisan route:cache
```

---

## 🆘 Troubleshooting

### "Connection refused" a la DB
- Verifica que Railway permita conexiones externas (está activo por defecto).
- Comprueba que la URL esté completa y sin espacios.
- Corre `./verify-db.sh` para diagnosticar.

### "SQLSTATE[08006] timeout"
- Railway puede estar en otra región. Considera mover la app a la misma región.
- Verifica tu firewall del VPS permite salida al puerto 33896.

### "No application encryption key has been specified"
- Falta `APP_KEY`. Genera una con `php artisan key:generate --show` y ponla en `.env` o como variable de entorno.

### Assets no cargan (CSS/JS 404)
- Asegúrate de haber corrido `npm run build` antes del deploy.
- En el VPS, ejecuta `php artisan storage:link`.

### Error 500 en producción
- Cambia temporalmente `APP_DEBUG=true` para ver el error.
- Revisa logs: `docker compose logs -f app` o `storage/logs/laravel.log`.

---

¿Dudas con algún paso? Vuelve a preguntar con el error específico.
