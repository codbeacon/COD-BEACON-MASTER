FROM ruby:2.7.2-buster

# Fix EOL Debian Buster repositories
RUN sed -i 's|http://deb.debian.org/debian |http://archive.debian.org/debian |g' /etc/apt/sources.list && \
    sed -i 's|http://security.debian.org/debian-security|http://archive.debian.org/debian-security|g' /etc/apt/sources.list && \
    sed -i '/buster-updates/d' /etc/apt/sources.list && \
    echo 'Acquire::Check-Valid-Until "false";' > /etc/apt/apt.conf.d/10no-check-valid-until

# Install libpq-dev for pg gem and shared-mime-info for mime types
RUN apt-get update -qq && \
    apt-get install -y --no-install-recommends \
      libpq-dev \
      shared-mime-info \
    && rm -rf /var/lib/apt/lists/*

# Install Node.js 16.x via binary and Yarn
RUN curl -fsSL https://nodejs.org/dist/v16.20.2/node-v16.20.2-linux-x64.tar.gz | tar -xz -C /usr/local --strip-components=1 && \
    npm install -g yarn

WORKDIR /app

# Install Ruby gems
COPY Gemfile Gemfile.lock ./
RUN bundle config set --local without 'development test' && \
    bundle install --jobs 4 --retry 3

# Install JS packages
COPY package.json yarn.lock ./
RUN yarn install --frozen-lockfile --production

# Copy application code
COPY . .

# ============================================================
# BUILD-PHASE ASSET COMPILATION
# Set ALL required ENV vars so initializers don't crash.
# SKIP_ACTIVE_RECORD_EAGER_LOAD skips active_model_cachers.
# These values are ONLY for build - Railway injects real values at runtime.
# ============================================================
ENV RAILS_ENV=production \
    NODE_ENV=production \
    RAILS_SERVE_STATIC_FILES=true \
    SKIP_ACTIVE_RECORD_EAGER_LOAD=true \
    SECRET_KEY_BASE=build-phase-dummy-key-not-used-at-runtime-abcdef1234567890 \
    SHOPIFY_API_KEY=905b9822f2a20aac6da537517148dea3 \
    SHOPIFY_API_SECRET=dummy_build_secret \
    DATABASE_URL=postgresql://postgres:KJLwqoMyXAWQLXkDrwfmFAfuWJHJjoti@turntable.proxy.rlwy.net:43832/railway \
    REDIS_URL=redis://default:zljEkhNYZvZbSRlXEaDtvlWvFkyTwnKr@switchback.proxy.rlwy.net:33816 \
    SLACK_WEBHOOK=https://hooks.slack.com/services/placeholder \
    SLACK_CHANNEL=general \
    SLACK_USERNAME=bot \
    APP_HOST=web-production-0b8c.up.railway.app \
    NODE_OPTIONS=--max-old-space-size=2048

# Clear bootsnap cache to ensure fresh eager loading
RUN rm -rf tmp/cache/bootsnap*

# Compile webpacker (JS/React bundles) then sprockets assets
RUN bundle exec rails webpacker:compile && \
    bundle exec rails assets:precompile

# ============================================================
# UNSET build-only vars so runtime uses real ENV from Railway
# ============================================================
ENV SKIP_ACTIVE_RECORD_EAGER_LOAD="" \
    SECRET_KEY_BASE="" \
    SHOPIFY_API_KEY="" \
    SHOPIFY_API_SECRET="" \
    DATABASE_URL="" \
    REDIS_URL="" \
    SLACK_WEBHOOK="" \
    SLACK_CHANNEL="" \
    SLACK_USERNAME="" \
    APP_HOST="" \
    NODE_OPTIONS=""

EXPOSE 3000

CMD ["bundle", "exec", "puma", "-C", "config/puma.rb"]
