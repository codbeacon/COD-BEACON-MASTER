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

# Install Node.js 16.x via binary (.tar.gz to avoid xz dependency) and Yarn
RUN curl -fsSL https://nodejs.org/dist/v16.20.2/node-v16.20.2-linux-x64.tar.gz | tar -xz -C /usr/local --strip-components=1 && \
    npm install -g yarn

WORKDIR /app

# Install Ruby gems (no --deployment to avoid vendor/bundle issues)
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
# SKIP_ACTIVE_RECORD_EAGER_LOAD prevents active_model_cachers
# in Shop model from connecting to DB during eager_load.
# ============================================================
ENV RAILS_ENV=production \
    NODE_ENV=production \
    SKIP_ACTIVE_RECORD_EAGER_LOAD=true \
    SECRET_KEY_BASE=build-phase-dummy-key-not-used-at-runtime-abcdef1234567890 \
    SHOPIFY_API_KEY=905b9822f2a20aac6da537517148dea3 \
    DATABASE_URL=postgresql://postgres:KJLwqoMyXAWQLXkDrwfmFAfuWJHJjoti@turntable.proxy.rlwy.net:43832/railway \
    REDIS_URL=redis://default:zljEkhNYZvZbSRlXEaDtvlWvFkyTwnKr@switchback.proxy.rlwy.net:33816 \
    RAILS_SERVE_STATIC_FILES=true

# Compile webpacker (JS/React bundles)
RUN bundle exec rails webpacker:compile

# Compile sprockets assets (CSS/images)
RUN bundle exec rails assets:precompile

# ============================================================
# UNSET build-only vars so runtime uses real ENV from Railway
# ============================================================
ENV SKIP_ACTIVE_RECORD_EAGER_LOAD="" \
    SECRET_KEY_BASE="" \
    SHOPIFY_API_KEY="" \
    DATABASE_URL="" \
    REDIS_URL=""

EXPOSE 3000

# Default: run Puma web server (Railway overrides via service start command)
CMD ["bundle", "exec", "puma", "-C", "config/puma.rb"]
