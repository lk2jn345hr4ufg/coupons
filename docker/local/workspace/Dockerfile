# syntax=docker/dockerfile:1.4
FROM php:8.3-cli-alpine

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
    bash \
    vim \
    nano \
    nodejs \
    npm \
    oniguruma-dev \
    libpng-dev \
    libjpeg-turbo-dev \
    freetype-dev \
    icu-dev \
    shadow

# Установка PHP расширений (редко меняются, ДОЛГО компилируются)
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

# Установка Composer
COPY --from=composer:latest /usr/bin/composer /usr/bin/composer

# Создаем пользователя www-data с правильными UID/GID
# UID 82 - это стандартный www-data в Alpine
RUN if ! id -u www-data > /dev/null 2>&1; then \
        addgroup -g 82 -S www-data && \
        adduser -u 82 -D -S -G www-data www-data; \
    fi

# Устанавливаем bash как shell по умолчанию для www-data
RUN sed -i 's#/bin/ash#/bin/bash#g' /etc/passwd

# Создаем .bashrc для удобства
RUN echo 'export PS1="\u@\h:\w\$ "' > /home/www-data/.bashrc && \
    echo 'alias ll="ls -lah"' >> /home/www-data/.bashrc && \
    echo 'alias art="php artisan"' >> /home/www-data/.bashrc && \
    chown www-data:www-data /home/www-data/.bashrc

# Рабочая директория
WORKDIR /var/www/src

# Переключаемся на www-data
USER www-data

CMD ["/bin/bash"]
