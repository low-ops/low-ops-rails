FROM ruby:4.0-bookworm AS build
WORKDIR /app

RUN apt-get update \
    && apt-get install -y --no-install-recommends build-essential libpq-dev \
    && rm -rf /var/lib/apt/lists/*

COPY Gemfile Gemfile.lock ./
RUN bundle config set --local without 'development' \
    && bundle install --jobs 4 --retry 3

COPY . .

FROM ruby:4.0-slim-bookworm
WORKDIR /app

RUN apt-get update \
    && apt-get install -y --no-install-recommends libpq5 curl \
    && rm -rf /var/lib/apt/lists/*

COPY --from=build /usr/local/bundle /usr/local/bundle
COPY --from=build /app /app

RUN chmod +x /app/entrypoint.sh \
    && mkdir -p /app/tmp/pids /app/log /app/storage /app/media/avatars

ENV RAILS_ENV=production \
    PORT=8000 \
    METRICS_PORT=8001 \
    DEBUG=true \
    SECRET_KEY_BASE=rails-insecure-change-me

EXPOSE 8000 8001

HEALTHCHECK --interval=10s --timeout=3s --start-period=120s --retries=3 \
  CMD curl -fsS http://127.0.0.1:8000/ready || exit 1

ENTRYPOINT ["./entrypoint.sh"]
CMD ["bundle", "exec", "puma", "-C", "config/puma.rb"]
