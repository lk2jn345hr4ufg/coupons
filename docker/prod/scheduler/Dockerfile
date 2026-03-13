FROM php:8.3-cli-alpine

LABEL maintainer="Coupon Production Team"

# Установка системных зависимостей
RUN apk add --no-cache \
    mysql-client \
    libzip-dev \
    zip \
    bash \
    oniguruma-dev \
    icu-dev \
    curl

# Установка supercronic
RUN curl -fsSL https://github.com/aptible/supercronic/releases/download/v0.2.29/supercronic-linux-amd64 -o /usr/local/bin/supercronic \
    && chmod +x /usr/local/bin/supercronic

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

# Создаем crontab файл для production
RUN echo "* * * * * cd /var/www/src && php artisan schedule:run >> /dev/null 2>&1" > /etc/crontab

USER www-data

# Запуск cron через supercronic
CMD ["supercronic", "/etc/crontab"]
