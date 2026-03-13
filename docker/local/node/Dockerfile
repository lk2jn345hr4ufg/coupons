FROM node:20-alpine

LABEL maintainer="Coupon Dev Team"

RUN apk add --no-cache git bash

WORKDIR /var/www/src

# 1️⃣ Копируем package.json + lock
COPY package*.json ./

# 2️⃣ Устанавливаем зависимости (vite тут появится)
RUN npm install

# 3️⃣ Копируем весь проект
COPY . .

# 4️⃣ Открываем порт Vite
EXPOSE 5173

# 5️⃣ Запуск dev сервера
CMD ["npm", "run", "dev", "--", "--host", "0.0.0.0"]
