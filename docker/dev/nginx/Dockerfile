FROM nginx:alpine

LABEL maintainer="Coupon Dev Team"

COPY nginx.conf /etc/nginx/nginx.conf
COPY default.conf /etc/nginx/conf.d/default.conf

# Copy HTTP Basic Auth password file
# Create .htpasswd on server before building: htpasswd -c .htpasswd username
COPY .htpasswd /etc/nginx/.htpasswd

# SSL сертификаты будут через Let's Encrypt volumes
EXPOSE 80 443

CMD ["nginx", "-g", "daemon off;"]
