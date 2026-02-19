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
# SKIP asset compilation during Docker build.
# Assets will be compiled at container startup via entrypoint.
# This avoids all Rails environment boot issues during build.
# ============================================================

EXPOSE 3000

# Copy and use entrypoint script for runtime compilation
COPY docker-entrypoint.sh /docker-entrypoint.sh
RUN chmod +x /docker-entrypoint.sh

ENTRYPOINT ["/docker-entrypoint.sh"]
CMD ["bundle", "exec", "puma", "-C", "config/puma.rb"]
