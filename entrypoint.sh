#!/bin/sh
set -e

log_json() {
  level=$1
  message=$2
  printf '{"timestamp":"%s","level":"%s","message":"%s"}\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$level" "$message"
}

if [ -n "$POSTGRES_HOST" ] && [ -n "$POSTGRES_DATABASE" ] && [ -n "$POSTGRES_USER" ] && [ -n "$POSTGRES_PASSWORD" ]; then
  log_json info "PostgreSQL env vars detected. Running db:prepare."
  if bundle exec rails db:prepare; then
    log_json info "Database prepare complete."
  else
    log_json warn "Database prepare failed. Continuing with available fallback."
  fi
else
  log_json warn "POSTGRES_* env vars not set. Skipping database setup and using in-memory fallback."
fi

exec "$@"
