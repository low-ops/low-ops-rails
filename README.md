# Low-Ops Rails Default Template

<p align="left">
  <img src="./images/logo.svg" height="50" width="60" alt="Low-Ops logo" style="background: white; padding: 20px; border-radius: 10px; margin-right: 20px; box-shadow: 0 4px 8px rgba(0,0,0,0.1)"/>
  <img src="./images/rails-logo.svg" height="50" width="60" alt="Rails logo" style="background: white; padding: 20px; border-radius: 10px; box-shadow: 0 4px 8px rgba(0,0,0,0.1)"/>
</p>

People desk starter: Rails, PostgreSQL, and S3-compatible storage.

## Local development

Requires Ruby 4.0+ (Homebrew: `brew install ruby`). Put it ahead of macOS system Ruby:

```bash
export PATH="/opt/homebrew/opt/ruby/bin:/opt/homebrew/lib/ruby/gems/4.0.0/bin:$PATH"
cp .env.example .env
bundle install
bin/rails server
```

Open http://localhost:8000

Without `POSTGRES_*` / `S3_*` env vars the app falls back to an in-memory users store and local `media/` storage.

## Docker

```bash
docker compose up --build
```

- App: `PORT` (default `8000`), health `GET /ready`
- Metrics: `METRICS_PORT` (default `8001`) Prometheus `/metrics`
- OpenAPI: `/openapi.yaml`
- Compose includes PostgreSQL and MinIO
