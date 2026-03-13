FROM nginx:alpine

# Копируем конфигурацию Nginx
COPY nginx.conf /etc/nginx/nginx.conf
COPY default.conf /etc/nginx/conf.d/default.conf

# Копируем SSL сертификаты
COPY ssl/coupon.local.crt /etc/nginx/ssl/coupon.local.crt
COPY ssl/coupon.local.key /etc/nginx/ssl/coupon.local.key

# Устанавливаем права доступа на SSL файлы
RUN chmod 644 /etc/nginx/ssl/coupon.local.crt && \
    chmod 600 /etc/nginx/ssl/coupon.local.key

EXPOSE 80 443

CMD ["nginx", "-g", "daemon off;"]
