# Low-Ops Rails Default Template

<p align="left">
  <img src="./images/logo.svg" height="50" width="60" alt="Low-Ops logo" style="background: white; padding: 20px; border-radius: 10px; margin-right: 20px; box-shadow: 0 4px 8px rgba(0,0,0,0.1)"/>
  <img src="./images/rails-logo.svg" height="50" width="60" alt="Rails logo" style="background: white; padding: 20px; border-radius: 10px; box-shadow: 0 4px 8px rgba(0,0,0,0.1)"/>
</p>

This template is a simple Ruby on Rails project with a People CRUD UI, PostgreSQL/S3 production backends, and local fallbacks.

## Getting Started

Requires Ruby 4.0+ (Homebrew: `brew install ruby`). Put it ahead of macOS system Ruby:

```bash
export PATH="/opt/homebrew/opt/ruby/bin:/opt/homebrew/lib/ruby/gems/4.0.0/bin:$PATH"
```

Then:

```bash
cp .env.example .env
bundle install
bin/rails server
```

Open http://localhost:8000

Without `POSTGRES_*` / `S3_*` env vars the app falls back to an in-memory users store and local `media/` storage (with console warnings).
