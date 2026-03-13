# syntax=docker/dockerfile:1.4
FROM php:8.3-fpm-alpine

LABEL maintainer="Coupon Dev Team"

# Установка системных зависимостей (редко меняются)
RUN --mount=type=cache,target=/var/cache/apk \
    apk add --no-cache \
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
    linux-headers \
    bash

# Установка PHP расширений для Laravel (редко меняются, ДОЛГО компилируются)
RUN docker-php-ext-configure gd --with-freetype --with-jpeg && \
    docker-php-ext-install -j$(nproc) \
    pdo_mysql \
    pdo_pgsql \
    mbstring \
    zip \
    exif \
    pcntl \
    bcmath \
    gd \
    intl

# Установка Redis расширения через PECL
RUN apk add --no-cache pcre-dev $PHPIZE_DEPS \
    && pecl install redis \
    && docker-php-ext-enable redis \
    && apk del pcre-dev $PHPIZE_DEPS

# Установка Xdebug для локальной разработки
RUN apk add --no-cache $PHPIZE_DEPS \
    && pecl install xdebug \
    && docker-php-ext-enable xdebug \
    && apk del $PHPIZE_DEPS

# Копируем конфигурацию PHP (меняется редко)
COPY php.ini /usr/local/etc/php/conf.d/custom.ini
COPY xdebug.ini /usr/local/etc/php/conf.d/docker-php-ext-xdebug.ini

# Установка Composer
COPY --from=composer:latest /usr/bin/composer /usr/bin/composer

# Создаем директорию для логов
RUN mkdir -p /var/log/php-fpm && chown www-data:www-data /var/log/php-fpm

# Рабочая директория
WORKDIR /var/www/src

# Права доступа
RUN chown -R www-data:www-data /var/www

USER www-data

EXPOSE 9000

CMD ["php-fpm"]
