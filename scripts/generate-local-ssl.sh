#!/bin/bash
set -e

echo "🔐 Generating self-signed SSL certificate for coupon.local..."
echo ""

# Создать папку для SSL если не существует
mkdir -p docker/local/nginx/ssl

# Проверка наличия openssl
if ! command -v openssl &> /dev/null; then
    echo "❌ Error: openssl is not installed"
    echo "Install it with: brew install openssl (macOS) or apt-get install openssl (Linux)"
    exit 1
fi

# Генерация сертификата
openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
  -keyout docker/local/nginx/ssl/coupon.local.key \
  -out docker/local/nginx/ssl/coupon.local.crt \
  -subj "/C=UK/ST=London/L=London/O=Coupon/CN=coupon.local" \
  -addext "subjectAltName=DNS:coupon.local,DNS:*.coupon.local"

# Установить правильные права доступа
chmod 644 docker/local/nginx/ssl/coupon.local.crt
chmod 600 docker/local/nginx/ssl/coupon.local.key

echo ""
echo "✅ SSL certificate generated successfully!"
echo ""
echo "📁 Files created:"
echo "   - docker/local/nginx/ssl/coupon.local.crt"
echo "   - docker/local/nginx/ssl/coupon.local.key"
echo ""
echo "📌 Next steps:"
echo ""
echo "1. Add to /etc/hosts (requires sudo):"
echo "   echo '127.0.0.1   coupon.local' | sudo tee -a /etc/hosts"
echo ""
echo "2. Trust the certificate in your system:"
echo "   - macOS: Open Keychain Access → File → Import Items → Select .crt file → Trust → Always Trust"
echo "   - Linux: sudo cp docker/local/nginx/ssl/coupon.local.crt /usr/local/share/ca-certificates/ && sudo update-ca-certificates"
echo ""
echo "3. Continue with: make start-local"
echo ""
