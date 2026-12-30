# syntax=docker/dockerfile:1
# Production image for AIDesk Mini.
# The named context "app" is passed at build time:
#   --build-context app="$BUILD_DIR"
# BUILD_DIR is a temporary copy of AIDesk Mini without secrets.
# The original application repository is not modified.

# -----------------------------------------------------------------------------
# Stage 1: Composer dependencies
# PHP CLI is enough here: this stage only installs vendor/.
# -----------------------------------------------------------------------------
FROM php:8.4-cli-bookworm AS vendor

# Composer binary comes from the official Composer image.
COPY --from=composer:2 /usr/bin/composer /usr/bin/composer

# unzip: Composer extracts dist packages from zip archives.
# pcntl: required by laravel/horizon during Composer platform checks.
RUN apt-get update && apt-get install -y --no-install-recommends unzip \
    && docker-php-ext-install pcntl \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app

# Copy lock files first so Docker can cache composer install.
COPY --from=app composer.json composer.lock ./

# --no-dev: skip test and local tools.
# --no-scripts: artisan is not in this stage yet; package discovery runs later.
RUN composer install \
    --no-dev \
    --no-scripts \
    --no-interaction \
    --prefer-dist \
    --optimize-autoloader

# -----------------------------------------------------------------------------
# Stage 2: Frontend build
# Landing and checkout pages load CSS/JS through Vite (@vite).
# Only public/build is copied into the final image.
# -----------------------------------------------------------------------------
FROM node:22-bookworm AS frontend

WORKDIR /app

COPY --from=app package.json package-lock.json ./
RUN npm ci

COPY --from=app . .
RUN npm run build

# -----------------------------------------------------------------------------
# Stage 3: Runtime
# nginx serves HTTP, php-fpm runs Laravel. Supervisor keeps both processes up.
# -----------------------------------------------------------------------------
FROM php:8.4-fpm-bookworm AS runtime

# System packages:
# nginx: HTTP server in front of php-fpm.
# supervisor: starts nginx and php-fpm in one container.
# libicu-dev: compile ext-intl.
# libpng-dev, libjpeg62-turbo-dev, libfreetype6-dev: compile ext-gd.
# libzip-dev: compile ext-zip.
# unzip: zip archives used by PHP tooling.
#
# PHP extensions:
# bcmath: precision math used by Laravel and HTTP libraries.
# gd: image handling.
# intl: localization and IDN.
# opcache: production opcode cache.
# pcntl: Horizon and queue worker signals.
# pdo_mysql: MySQL connections.
# zip: archive support.
# redis: cache and Horizon queues.
RUN apt-get update && apt-get install -y --no-install-recommends \
        nginx \
        supervisor \
        libicu-dev \
        libpng-dev \
        libjpeg62-turbo-dev \
        libfreetype6-dev \
        libzip-dev \
        unzip \
    && docker-php-ext-configure gd --with-freetype --with-jpeg \
    && docker-php-ext-install -j"$(nproc)" \
        bcmath \
        gd \
        intl \
        opcache \
        pcntl \
        pdo_mysql \
        zip \
    && pecl install redis \
    && docker-php-ext-enable redis \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /var/www/html

# Application source, then artifacts from earlier stages.
COPY --from=app --chown=www-data:www-data . .
COPY --from=vendor --chown=www-data:www-data /app/vendor ./vendor
COPY --from=frontend --chown=www-data:www-data /app/public/build ./public/build

# Runtime configs from this repository.
COPY nginx.conf /etc/nginx/sites-available/default
COPY php-fpm.conf /usr/local/etc/php-fpm.d/zz-app.conf
COPY supervisord.conf /etc/supervisor/conf.d/supervisord.conf

# Enable the nginx site, prepare writable Laravel dirs,
# rebuild package cache without require-dev providers,
# then give www-data write access to storage and bootstrap/cache.
RUN rm -f /etc/nginx/sites-enabled/default \
    && ln -s /etc/nginx/sites-available/default /etc/nginx/sites-enabled/default \
    && mkdir -p storage/framework/cache/data storage/framework/sessions storage/framework/views storage/logs bootstrap/cache \
    && rm -f bootstrap/cache/packages.php bootstrap/cache/services.php bootstrap/cache/config.php \
    && APP_KEY="base64:$(php -r 'echo base64_encode(random_bytes(32));')" php artisan package:discover --ansi \
    && chown -R www-data:www-data storage bootstrap/cache \
    && chmod -R ug+rwx storage bootstrap/cache

EXPOSE 80

CMD ["/usr/bin/supervisord", "-n", "-c", "/etc/supervisor/conf.d/supervisord.conf"]
