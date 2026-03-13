FROM php:8.3-fpm-alpine

LABEL maintainer="Coupon Production Team"

# Установка системных зависимостей
RUN apk add --no-cache \
    mysql-client \
    postgresql-dev \
    libzip-dev \
    zip \
    unzip \
    git \
    curl \
    oniguruma-dev \
    libpng-dev \
    libjpeg-turbo-dev \
    freetype-dev \
    icu-dev \
    bash \
    nodejs \
    npm

# Установка PHP расширений для Laravel
RUN docker-php-ext-configure gd --with-freetype --with-jpeg && \
    docker-php-ext-install \
    pdo_mysql \
    pdo_pgsql \
    mbstring \
    zip \
    exif \
    pcntl \
    bcmath \
    gd \
    intl

# Установка Redis расширения
RUN apk add --no-cache pcre-dev $PHPIZE_DEPS \
    && pecl install redis \
    && docker-php-ext-enable redis

# Включить OPcache для производительности (production)
RUN docker-php-ext-enable opcache

# Установка Composer
COPY --from=composer:latest /usr/bin/composer /usr/bin/composer

# Копируем конфигурацию PHP (production)
COPY php.ini /usr/local/etc/php/conf.d/custom.ini
COPY opcache.ini /usr/local/etc/php/conf.d/opcache.ini

# Создаем директорию для логов
RUN mkdir -p /var/log/php-fpm && chown www-data:www-data /var/log/php-fpm

# Рабочая директория
WORKDIR /var/www/src

# Права доступа
RUN chown -R www-data:www-data /var/www

USER www-data

EXPOSE 9000

CMD ["php-fpm"]
