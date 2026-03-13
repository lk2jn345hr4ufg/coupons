FROM php:8.3-cli-alpine

LABEL maintainer="Coupon Production Team"

# Установка системных зависимостей
RUN apk add --no-cache \
    mysql-client \
    libzip-dev \
    zip \
    bash \
    oniguruma-dev \
    icu-dev

# Установка PHP расширений
RUN docker-php-ext-install \
    pdo_mysql \
    mbstring \
    zip \
    pcntl \
    bcmath \
    intl

# Установка Redis расширения
RUN apk add --no-cache pcre-dev $PHPIZE_DEPS \
    && pecl install redis \
    && docker-php-ext-enable redis

# Рабочая директория
WORKDIR /var/www/src

USER www-data

# Запуск queue worker (production - more aggressive)
CMD ["php", "artisan", "queue:work", "redis", "--tries=3", "--timeout=90", "--sleep=3", "--max-jobs=1000", "--max-time=3600"]
