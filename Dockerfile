FROM php:8.6-cli
RUN apt-get update && apt-get install -y --no-install-recommends libpq-dev git unzip postgresql-client && rm -rf /var/lib/apt/lists/* \
 && docker-php-ext-install pdo_pgsql pcntl
COPY --from=composer:latest /usr/bin/composer /usr/bin/composer
WORKDIR /app
