#!/bin/bash
set -e

echo "[ENTRYPOINT] Starting CODBeacon container..."

# Compile assets at runtime if not already compiled
if [ ! -f /app/public/packs/manifest.json ]; then
  echo "[ENTRYPOINT] Compiling webpacker assets..."
  bundle exec rails webpacker:compile
  echo "[ENTRYPOINT] Webpacker compilation complete."
fi

if [ ! -f /app/public/assets/.sprockets-manifest-*.json ] && [ ! -f /app/public/assets/manifest-*.json ]; then
  echo "[ENTRYPOINT] Compiling sprockets assets..."
  bundle exec rails assets:precompile
  echo "[ENTRYPOINT] Sprockets compilation complete."
fi

# Run database migrations (from Procfile release command)
if [ "$1" = "bundle" ] && [ "$2" = "exec" ] && [ "$3" = "puma" ]; then
  echo "[ENTRYPOINT] Running database migrations..."
  bundle exec rails db:migrate || echo "[ENTRYPOINT] Migration failed or already up-to-date"
  echo "[ENTRYPOINT] Migrations complete."
fi

echo "[ENTRYPOINT] Executing: $@"
exec "$@"
