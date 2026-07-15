# syntax=docker/dockerfile:1
# ============================================================
# Dockerfile for Laravel Chat on Railway / Render / Fly.io / VPS
# Multi-stage build: build assets, then ship a small runtime
# ============================================================

# ----------------- 1. Build stage (Node + PHP for assets) -----------------
FROM node:20-bookworm-slim AS assets

WORKDIR /app

# Copy package manifests first for better layer caching
COPY package.json package-lock.json* ./

# Install npm dependencies (use npm ci if lockfile exists, fallback to npm install)
RUN if [ -f package-lock.json ]; then npm ci; else npm install; fi

# Copy the rest of the source
COPY . .

# Build production assets via Vite
RUN npm run build


# ----------------- 2. Runtime stage (PHP + Apache/Nginx via php-fpm + Nginx) -----------------
FROM php:8.3-fpm-alpine AS runtime

# System dependencies
RUN apk add --no-cache \
        nginx \
        postgresql-libs \
        postgresql-dev \
        libzip-dev \
        libpng-dev \
        libjpeg-turbo-dev \
        freetype-dev \
        icu-dev \
        oniguruma-dev \
        git \
        curl \
        bash \
        supervisor \
    && docker-php-ext-configure gd --with-freetype --with-jpeg \
    && docker-php-ext-install -j$(nproc) \
        pdo_pgsql \
        pgsql \
        pdo \
        mbstring \
        zip \
        gd \
        intl \
        bcmath \
        opcache \
    && apk del postgresql-dev libzip-dev libpng-dev libjpeg-turbo-dev freetype-dev icu-dev oniguruma-dev

# Install Composer
COPY --from=composer:2 /usr/bin/composer /usr/bin/composer

# Set working directory
WORKDIR /var/www/html

# Copy application source
COPY --chown=www-data:www-data . .

# Copy built assets from the previous stage
COPY --from=assets --chown=www-data:www-data /app/public/build ./public/build

# Install PHP dependencies (no dev in production)
RUN composer install --no-dev --optimize-autoloader --no-interaction --no-ansi \
    && composer clear-cache

# Permissions: Laravel needs to write to storage and bootstrap/cache
RUN mkdir -p storage/framework/sessions storage/framework/views storage/framework/cache/data storage/logs bootstrap/cache \
    && chown -R www-data:www-data storage bootstrap/cache \
    && chmod -R ug+rwX storage bootstrap/cache

# Configure PHP for production
RUN echo "memory_limit=256M" >> /usr/local/etc/php/conf.d/docker-php-prod.ini \
    && echo "upload_max_filesize=20M" >> /usr/local/etc/php/conf.d/docker-php-prod.ini \
    && echo "post_max_size=20M" >> /usr/local/etc/php/conf.d/docker-php-prod.ini \
    && echo "opcache.enable=1" >> /usr/local/etc/php/conf.d/docker-php-prod.ini \
    && echo "opcache.memory_consumption=128" >> /usr/local/etc/php/conf.d/docker-php-prod.ini \
    && echo "opcache.max_accelerated_files=10000" >> /usr/local/etc/php/conf.d/docker-php-prod.ini \
    && echo "opcache.validate_timestamps=0" >> /usr/local/etc/php/conf.d/docker-php-prod.ini \
    && echo "expose_php=0" >> /usr/local/etc/php/conf.d/docker-php-prod.ini

# Nginx config
RUN mkdir -p /var/run/nginx
COPY <<'EOF' /etc/nginx/http.d/default.conf
server {
    listen 8080 default_server;
    listen [::]:8080 default_server;
    server_name _;
    root /var/www/html/public;
    index index.php index.html;

    client_max_body_size 20M;

    # Security headers
    add_header X-Frame-Options "SAMEORIGIN" always;
    add_header X-Content-Type-Options "nosniff" always;
    add_header X-XSS-Protection "1; mode=block" always;
    add_header Referrer-Policy "strict-origin-when-cross-origin" always;

    # Logs
    access_log /dev/stdout;
    error_log  /dev/stderr;

    location = /favicon.ico { access_log off; log_not_found off; }
    location = /robots.txt  { access_log off; log_not_found off; }

    location / {
        try_files $uri $uri/ /index.php?$query_string;
    }

    # Cache static assets from Vite
    location ~* \.(css|js|jpg|jpeg|png|gif|ico|woff|woff2|ttf|svg)$ {
        expires 1y;
        add_header Cache-Control "public, immutable";
        access_log off;
        try_files $uri /index.php?$query_string;
    }

    location ~ \.php$ {
        fastcgi_pass 127.0.0.1:9000;
        fastcgi_param SCRIPT_FILENAME $realpath_root$fastcgi_script_name;
        include fastcgi_params;
        fastcgi_hide_header X-Powered-By;
        fastcgi_read_timeout 60;
    }

    location ~ /\.(?!well-known).* {
        deny all;
    }
}
EOF

# Supervisor config: run both php-fpm and nginx
COPY <<'EOF' /etc/supervisor/conf.d/app.conf
[supervisord]
nodaemon=true
logfile=/dev/stdout
logfile_maxbytes=0
pidfile=/tmp/supervisord.pid

[program:php-fpm]
command=php-fpm -F
autostart=true
autorestart=true
stdout_logfile=/dev/stdout
stdout_logfile_maxbytes=0
stderr_logfile=/dev/stderr
stderr_logfile_maxbytes=0

[program:nginx]
command=nginx -g 'daemon off;'
autostart=true
autorestart=true
stdout_logfile=/dev/stdout
stdout_logfile_maxbytes=0
stderr_logfile=/dev/stderr
stderr_logfile_maxbytes=0
EOF

# Railway entrypoint: prepare app, run migrations, start supervisor
COPY <<'EOF' /usr/local/bin/entrypoint.sh
#!/usr/bin/env bash
set -e

# Allow overriding the bind port (Render, Fly.io, Koyeb, etc.)
export PORT="${PORT:-8080}"

# If DATABASE_URL is set, parse it with PHP (handles special chars in password)
if [ -n "$DATABASE_URL" ]; then
    echo "Parsing DATABASE_URL..."
    # Use PHP for reliable URL parsing (handles URL-encoded passwords)
    PARSED=$(php -r '
        $url = getenv("DATABASE_URL");
        $parts = parse_url($url);
        if ($parts === false) exit(1);
        $host = $parts["host"] ?? "";
        $port = $parts["port"] ?? 5432;
        $user = $parts["user"] ?? "";
        $pass = isset($parts["pass"]) ? urldecode($parts["pass"]) : "";
        $path = ltrim($parts["path"] ?? "", "/");
        echo implode("\n", [$host, $port, $user, $pass, $path]);
    ')
    DB_HOST=$(echo "$PARSED" | sed -n '1p')
    DB_PORT=$(echo "$PARSED" | sed -n '2p')
    DB_USERNAME=$(echo "$PARSED" | sed -n '3p')
    DB_PASSWORD=$(echo "$PARSED" | sed -n '4p')
    DB_DATABASE=$(echo "$PARSED" | sed -n '5p')

    export DB_CONNECTION=pgsql
    [ -n "$DB_HOST" ]  && export DB_HOST="$DB_HOST"
    [ -n "$DB_PORT" ]  && export DB_PORT="$DB_PORT"
    [ -n "$DB_USERNAME" ]  && export DB_USERNAME="$DB_USERNAME"
    [ -n "$DB_PASSWORD" ]  && export DB_PASSWORD="$DB_PASSWORD"
    [ -n "$DB_DATABASE" ] && export DB_DATABASE="$DB_DATABASE"

    echo "  DB host: $DB_HOST:$DB_PORT, db: $DB_DATABASE, user: $DB_USERNAME"
fi

# Generate APP_KEY if missing (Laravel needs this for encryption)
if [ -z "$APP_KEY" ] || [ "$APP_KEY" = "base64:" ]; then
    echo "Generating APP_KEY..."
    php artisan key:generate --force
fi

# Wait for DB to be reachable (up to 60 seconds)
echo "Waiting for database at ${DB_HOST}:${DB_PORT}..."
for i in $(seq 1 30); do
    if php -r "
        try {
            \$pdo = new PDO(
                'pgsql:host=' . getenv('DB_HOST') . ';port=' . getenv('DB_PORT', '5432') . ';dbname=' . getenv('DB_DATABASE') . ';connect_timeout=3',
                getenv('DB_USERNAME'),
                getenv('DB_PASSWORD'),
                [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION]
            );
            exit(0);
        } catch (\Throwable \$e) {
            fwrite(STDERR, '  ' . \$e->getMessage() . PHP_EOL);
            exit(1);
        }
    " 2>/dev/null; then
        echo "  Database is reachable."
        break
    fi
    echo "  attempt $i/30: DB not ready, retrying in 2s..."
    sleep 2
    if [ $i -eq 30 ]; then
        echo "ERROR: Could not connect to the database after 60 seconds. Exiting."
        exit 1
    fi
done

# Run migrations (force, no interaction)
echo "Running migrations..."
php artisan migrate --force

# Optionally seed on first deploy (only if DB looks empty)
if [ "${RUN_SEEDER:-false}" = "true" ]; then
    echo "Running seeder (RUN_SEEDER=true)..."
    php artisan db:seed --force
fi

# Cache config and routes for performance (skip if APP_DEBUG=true for easier iteration)
if [ "${APP_DEBUG:-false}" != "true" ]; then
    echo "Caching config, routes, views..."
    php artisan config:cache
    php artisan route:cache
    php artisan view:cache
fi

# Create storage symlink if not present
php artisan storage:link 2>/dev/null || true

echo "Starting supervisor (php-fpm + nginx) on port ${PORT}..."
# Override nginx listen port if PORT is set
if [ -n "$PORT" ] && [ "$PORT" != "8080" ]; then
    sed -i "s/listen 8080/listen ${PORT}/g" /etc/nginx/http.d/default.conf
fi

exec /usr/bin/supervisord -c /etc/supervisor/conf.d/app.conf
EOF

RUN chmod +x /usr/local/bin/entrypoint.sh

EXPOSE 8080

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
