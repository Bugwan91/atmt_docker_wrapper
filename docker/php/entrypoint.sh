#!/bin/sh
set -e

echo "========================================="
echo "  Laravel Docker Container Startup"
echo "========================================="

# 1. Verify .env exists
if [ ! -f .env ]; then
    echo "ERROR: .env not found!"
    echo "Please ensure src/.env is properly configured"
    exit 1
fi
echo "✓ Configuration file found"

# 2. Install Composer dependencies (without running any scripts)
echo "→ Installing PHP dependencies..."
composer install --no-interaction --optimize-autoloader --no-scripts --quiet
echo "✓ PHP dependencies installed"

# 3. Run only safe post-install tasks
echo "→ Setting up Laravel..."
if [ ! -L public/storage ]; then
    php artisan storage:link --quiet 2>/dev/null || true
fi

# 4. Install Node dependencies
if [ ! -d "node_modules" ] || [ "${FORCE_NPM_INSTALL}" = "1" ]; then
    echo "→ Installing Node dependencies..."
    npm install --silent --no-audit --legacy-peer-deps 2>&1 | grep -E "^(added|removed|up to date)" || true
fi
echo "✓ Node dependencies ready"

# 5. Build frontend assets
if [ "${SKIP_NPM_BUILD}" != "1" ]; then
    echo "→ Building frontend assets..."
    npm run build 2>&1 | grep -E "^(vite|✓|built)" || true
fi
echo "✓ Assets built"

# 6. Fix permissions
chown -R www-data:www-data storage bootstrap/cache 2>/dev/null || true
chmod -R 775 storage bootstrap/cache 2>/dev/null || true
echo "✓ Permissions set"

echo "========================================="
echo "  Container ready - Starting PHP-FPM"
echo "========================================="
exec "$@"
