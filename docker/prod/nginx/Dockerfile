FROM nginx:alpine

LABEL maintainer="Coupon Production Team"

COPY nginx.conf /etc/nginx/nginx.conf
COPY default.conf /etc/nginx/conf.d/default.conf

# SSL сертификаты будут через Let's Encrypt volumes
EXPOSE 80 443

CMD ["nginx", "-g", "daemon off;"]
