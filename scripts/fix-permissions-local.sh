#!/bin/bash

# Fix permissions for LOCAL development
# This script ensures Laravel storage/ and bootstrap/cache/ are writable by Docker containers

set -e

# Colors
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${GREEN}🔧 Fixing permissions for LOCAL development...${NC}"
echo ""

# Создать необходимые директории
echo "Creating required directories..."
mkdir -p src/storage/framework/cache
mkdir -p src/storage/framework/sessions
mkdir -p src/storage/framework/views
mkdir -p src/storage/framework/testing
mkdir -p src/storage/logs
mkdir -p src/storage/app/public
mkdir -p src/bootstrap/cache

# Определить платформу и установить права
if [[ "$OSTYPE" == "linux-gnu"* ]]; then
    # Linux - установить владельца UID 82 (www-data в Alpine)
    echo -e "${YELLOW}Detected Linux${NC}"
    echo "Setting owner to UID 82 (www-data)..."

    if command -v sudo &> /dev/null; then
        sudo chown -R 82:82 src/storage src/bootstrap/cache

        # Установить 775 для директорий, 664 для файлов
        echo "Setting permissions: 775 for directories, 664 for files..."
        sudo find src/storage -type d -exec chmod 775 {} \;
        sudo find src/storage -type f -exec chmod 664 {} \;
        sudo find src/bootstrap/cache -type d -exec chmod 775 {} \;
        sudo find src/bootstrap/cache -type f -exec chmod 664 {} \;
    else
        echo -e "${YELLOW}⚠️  sudo not available, trying without...${NC}"
        chown -R 82:82 src/storage src/bootstrap/cache 2>/dev/null || {
            echo -e "${YELLOW}⚠️  Cannot change owner without sudo${NC}"
            echo "Run: sudo chown -R 82:82 src/storage src/bootstrap/cache"
        }

        # Установить 775 для директорий, 664 для файлов
        echo "Setting permissions: 775 for directories, 664 for files..."
        find src/storage -type d -exec chmod 775 {} \;
        find src/storage -type f -exec chmod 664 {} \;
        find src/bootstrap/cache -type d -exec chmod 775 {} \;
        find src/bootstrap/cache -type f -exec chmod 664 {} \;
    fi

elif [[ "$OSTYPE" == "darwin"* ]]; then
    # macOS - Docker Desktop синхронизирует права автоматически
    echo -e "${YELLOW}Detected macOS${NC}"
    echo "Setting permissions (Docker Desktop will sync owner)..."

    # Установить 775 для директорий, 664 для файлов
    echo "Setting permissions: 775 for directories, 664 for files..."
    find src/storage -type d -exec chmod 775 {} \;
    find src/storage -type f -exec chmod 664 {} \;
    find src/bootstrap/cache -type d -exec chmod 775 {} \;
    find src/bootstrap/cache -type f -exec chmod 664 {} \;

else
    # Windows/WSL/Other
    echo -e "${YELLOW}Detected Windows/WSL/Other${NC}"
    echo "Setting permissions..."

    # Установить 775 для директорий, 664 для файлов
    echo "Setting permissions: 775 for directories, 664 for files..."
    find src/storage -type d -exec chmod 775 {} \;
    find src/storage -type f -exec chmod 664 {} \;
    find src/bootstrap/cache -type d -exec chmod 775 {} \;
    find src/bootstrap/cache -type f -exec chmod 664 {} \;
fi

echo ""
echo -e "${GREEN}✅ Permissions fixed!${NC}"
echo ""
echo "Verify with:"
echo "  ls -la src/storage"
echo "  ls -la src/bootstrap/cache"
echo ""
echo "Expected owner on Linux: 82 (www-data)"
echo "Expected permissions:"
echo "  - Directories: 775 (drwxrwxr-x)"
echo "  - Files: 664 (-rw-rw-r--)"
