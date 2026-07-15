#!/usr/bin/env bash
# ============================================================
# verify-db.sh — Verifica la conexión a PostgreSQL de Railway
# ============================================================
# Uso:
#   ./verify-db.sh                              # usa .env
#   ./verify-db.sh "postgresql://..."           # usa URL explícita
# ============================================================
set -e

# Colores
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${YELLOW}🔍 Verificando conexión a PostgreSQL...${NC}"

# Determinar la URL de conexión
DB_URL="${1:-${DATABASE_URL:-}}"

# Si no se pasó por argumento ni por env, intentar leer del .env
if [ -z "$DB_URL" ] && [ -f .env ]; then
    DB_URL=$(grep -E "^DATABASE_URL=" .env | head -1 | cut -d'=' -f2- | tr -d '"' || true)
fi

if [ -z "$DB_URL" ]; then
    echo -e "${RED}❌ No se encontró DATABASE_URL.${NC}"
    echo "   Pásala como argumento: ./verify-db.sh 'postgresql://...'"
    echo "   O define la variable de entorno DATABASE_URL"
    exit 1
fi

echo -e "${YELLOW}   URL: ${DB_URL%%@*}@***${NC}"

# Probar conexión con PHP (si está disponible) o psql
if command -v php >/dev/null 2>&1 && php -m 2>/dev/null | grep -q pdo_pgsql; then
    echo -e "${YELLOW}   Probando con PHP pdo_pgsql...${NC}"
    php -r '
        $url = $argv[1];
        $parts = parse_url($url);
        if ($parts === false) { echo "❌ URL inválida\n"; exit(1); }
        $host = $parts["host"] ?? "";
        $port = $parts["port"] ?? 5432;
        $user = $parts["user"] ?? "";
        $pass = isset($parts["pass"]) ? urldecode($parts["pass"]) : "";
        $db = ltrim($parts["path"] ?? "", "/");
        try {
            $pdo = new PDO(
                "pgsql:host=$host;port=$port;dbname=$db;connect_timeout=10",
                $user, $pass,
                [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION]
            );
            $version = $pdo->query("SELECT version()")->fetchColumn();
            $count = $pdo->query("SELECT count(*) FROM information_schema.tables WHERE table_schema = '\''public'\''")->fetchColumn();
            echo "✅ Conexión exitosa!\n";
            echo "   Host:     $host:$port\n";
            echo "   DB:       $db\n";
            echo "   Usuario:  $user\n";
            echo "   Versión:  $version\n";
            echo "   Tablas en schema public: $count\n";
            if ($count == 0) {
                echo "\n⚠️  La DB está vacía. Ejecuta las migraciones:\n";
                echo "   docker compose run --rm app php artisan migrate --force\n";
            } else {
                $tables = $pdo->query("SELECT table_name FROM information_schema.tables WHERE table_schema = '\''public'\'' ORDER BY 1")->fetchAll(PDO::FETCH_COLUMN);
                echo "   Tablas:   " . implode(", ", $tables) . "\n";
            }
        } catch (Throwable $e) {
            echo "❌ Error de conexión: " . $e->getMessage() . "\n";
            exit(1);
        }
    ' "$DB_URL"

elif command -v psql >/dev/null 2>&1; then
    echo -e "${YELLOW}   Probando con psql...${NC}"
    PGPASSWORD=$(echo "$DB_URL" | sed -E 's|^postgresql://[^:]+:([^@]+)@.*|\1|') \
    psql "$DB_URL" -c "SELECT version();" -c "SELECT count(*) FROM information_schema.tables WHERE table_schema = 'public';"

else
    echo -e "${RED}❌ Necesitas PHP con pdo_pgsql o psql instalados para verificar la conexión.${NC}"
    exit 1
fi

echo -e "${GREEN}✅ Verificación completada.${NC}"
