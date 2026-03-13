.PHONY: help

# Включить BuildKit для ускорения сборки
export DOCKER_BUILDKIT=1
export COMPOSE_DOCKER_CLI_BUILD=1

# Определение Docker Compose команды (v1 или v2)
DOCKER_COMPOSE := $(shell which docker-compose 2>/dev/null)
ifeq ($(DOCKER_COMPOSE),)
	DOCKER_COMPOSE := docker compose
else
	DOCKER_COMPOSE := docker-compose
endif

# Цвета для вывода
GREEN  := $(shell tput -Txterm setaf 2)
YELLOW := $(shell tput -Txterm setaf 3)
WHITE  := $(shell tput -Txterm setaf 7)
RESET  := $(shell tput -Txterm sgr0)

help: ## Показать помощь
	@echo ""
	@echo "$(GREEN)Coupon Backend - Docker Management$(RESET)"
	@echo ""
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  $(YELLOW)%-25s$(RESET) %s\n", $$1, $$2}'
	@echo ""

##@ LOCAL окружение (coupon.local)

local-setup: ## Первоначальная настройка LOCAL окружения
	@echo "$(GREEN)Setting up LOCAL environment...$(RESET)"
	@./scripts/generate-local-ssl.sh
	@if [ ! -f src/.env ]; then \
		cp .env.local.example src/.env; \
		echo "$(GREEN)✅ .env file created from .env.local.example$(RESET)"; \
	else \
		echo "$(YELLOW)⚠️  .env file already exists, skipping$(RESET)"; \
	fi
	@echo ""
	@echo "$(GREEN)✅ LOCAL setup complete!$(RESET)"
	@echo "$(YELLOW)Next steps:$(RESET)"
	@echo "  1. Ensure '127.0.0.1 coupon.local' is in /etc/hosts"
	@echo "  2. Run: make start-local"
	@echo ""

start-local: ## Запустить LOCAL окружение
	@echo "$(GREEN)Starting LOCAL environment...$(RESET)"
	$(DOCKER_COMPOSE) -f docker-compose.local.yml up -d
	@echo ""
	@echo "$(GREEN)✅ LOCAL started successfully!$(RESET)"
	@echo ""
	@echo "$(YELLOW)Access points:$(RESET)"
	@echo "  • Application: https://coupon.local"
	@echo "  • Vite HMR:    https://coupon.local:5173"
	@echo "  • MySQL:       localhost:3306"
	@echo "  • Redis:       localhost:6379"
	@echo ""
	@echo "$(YELLOW)Useful commands:$(RESET)"
	@echo "  • make logs-local      - View logs"
	@echo "  • make cli-local       - Enter workspace"
	@echo "  • make ps              - Show containers status"
	@echo ""

stop-local: ## Остановить LOCAL окружение
	@echo "$(GREEN)Stopping LOCAL environment...$(RESET)"
	$(DOCKER_COMPOSE) -f docker-compose.local.yml down
	@echo "$(GREEN)✅ LOCAL stopped$(RESET)"

restart-local: ## Перезапустить LOCAL окружение
	@echo "$(GREEN)Restarting LOCAL environment...$(RESET)"
	$(DOCKER_COMPOSE) -f docker-compose.local.yml restart
	@echo "$(GREEN)✅ LOCAL restarted$(RESET)"

logs-local: ## Логи LOCAL окружения
	$(DOCKER_COMPOSE) -f docker-compose.local.yml logs -f

build-local: ## Собрать LOCAL контейнеры (с использованием кеша)
	@echo "$(GREEN)Building LOCAL containers...$(RESET)"
	$(DOCKER_COMPOSE) -f docker-compose.local.yml build
	@echo "$(GREEN)✅ Build complete$(RESET)"

build-local-fresh: ## Полная пересборка LOCAL БЕЗ кеша
	@echo "$(YELLOW)Rebuilding LOCAL from scratch (no cache)...$(RESET)"
	$(DOCKER_COMPOSE) -f docker-compose.local.yml build --no-cache
	@echo "$(GREEN)✅ Fresh build complete$(RESET)"

cli-local: ## Подключиться к workspace LOCAL
	@echo "$(GREEN)Entering workspace...$(RESET)"
	$(DOCKER_COMPOSE) -f docker-compose.local.yml exec workspace bash

install-local: ## Установить зависимости (composer + npm)
	@echo "$(GREEN)Installing dependencies...$(RESET)"
	$(DOCKER_COMPOSE) -f docker-compose.local.yml exec -T workspace composer install
	$(DOCKER_COMPOSE) -f docker-compose.local.yml exec -T workspace npm install
	@echo "$(GREEN)✅ Dependencies installed$(RESET)"

key-local: ## Генерировать APP_KEY
	@echo "$(GREEN)Generating APP_KEY...$(RESET)"
	$(DOCKER_COMPOSE) -f docker-compose.local.yml exec -T workspace php artisan key:generate
	@echo "$(GREEN)✅ APP_KEY generated$(RESET)"

migrate-local: ## Запустить миграции LOCAL
	@echo "$(GREEN)Running migrations...$(RESET)"
	$(DOCKER_COMPOSE) -f docker-compose.local.yml exec -T workspace php artisan migrate
	@echo "$(GREEN)✅ Migrations complete$(RESET)"

fresh-local: ## Fresh migration + seed LOCAL
	@echo "$(YELLOW)⚠️  This will drop all tables and reseed!$(RESET)"
	@read -p "Are you sure? [y/N] " -n 1 -r; \
	echo; \
	if [[ $$REPLY =~ ^[Yy]$$ ]]; then \
		$(DOCKER_COMPOSE) -f docker-compose.local.yml exec -T workspace php artisan migrate:fresh --seed; \
		echo "$(GREEN)✅ Database refreshed$(RESET)"; \
	else \
		echo "$(YELLOW)Cancelled$(RESET)"; \
	fi

seed-local: ## Запустить seeders
	@echo "$(GREEN)Running seeders...$(RESET)"
	$(DOCKER_COMPOSE) -f docker-compose.local.yml exec -T workspace php artisan db:seed
	@echo "$(GREEN)✅ Seeding complete$(RESET)"

tinker-local: ## Запустить tinker
	$(DOCKER_COMPOSE) -f docker-compose.local.yml exec workspace php artisan tinker

test-local: ## Запустить тесты
	@echo "$(GREEN)Running tests...$(RESET)"
	$(DOCKER_COMPOSE) -f docker-compose.local.yml exec -T workspace php artisan test

optimize-local: ## Оптимизация (clear caches)
	@echo "$(GREEN)Clearing caches...$(RESET)"
	$(DOCKER_COMPOSE) -f docker-compose.local.yml exec -T workspace php artisan optimize:clear
	@echo "$(GREEN)✅ Caches cleared$(RESET)"

fix-permissions: ## Исправить права для LOCAL окружения (storage, bootstrap/cache)
	@bash scripts/fix-permissions-local.sh

npm-dev: ## Запустить npm dev (если не используете node контейнер)
	$(DOCKER_COMPOSE) -f docker-compose.local.yml exec -T workspace npm run dev

npm-build: ## Собрать production assets
	@echo "$(GREEN)Building production assets...$(RESET)"
	$(DOCKER_COMPOSE) -f docker-compose.local.yml exec -T workspace npm run build
	@echo "$(GREEN)✅ Assets built$(RESET)"

##@ DEV команды (удаленный сервер)

dev-setup: ## Настроить DEV окружение
	@echo "$(GREEN)Setting up DEV environment...$(RESET)"
	@echo ""
	@echo "$(YELLOW)Step 1: Docker Compose .env$(RESET)"
	@if [ ! -f .env ]; then \
		cp .env.example .env; \
		echo "$(GREEN)✅ .env created from .env.example (root directory)$(RESET)"; \
		echo "$(YELLOW)⚠️  ВАЖНО: Отредактируйте .env и измените пароли!$(RESET)"; \
	else \
		echo "$(YELLOW)⚠️  .env already exists in root directory$(RESET)"; \
	fi
	@echo ""
	@echo "$(YELLOW)Step 2: Laravel .env$(RESET)"
	@if [ ! -f src/.env ]; then \
		cp .env.dev.example src/.env; \
		echo "$(GREEN)✅ src/.env created from .env.dev.example$(RESET)"; \
		echo "$(YELLOW)⚠️  ВАЖНО: Синхронизируйте пароли с .env из корня!$(RESET)"; \
	else \
		echo "$(YELLOW)⚠️  src/.env already exists$(RESET)"; \
	fi
	@echo ""
	@echo "$(GREEN)✅ DEV setup complete!$(RESET)"
	@echo ""
	@echo "$(YELLOW)Next steps:$(RESET)"
	@echo "  1. Edit .env (root) - set strong passwords for MySQL/Redis"
	@echo "  2. Edit src/.env - use SAME passwords as in root .env"
	@echo "  3. Ensure domain dev.discountmum.co.uk points to this server"
	@echo "  4. Run: make build-dev && make start-dev"
	@echo ""

build-dev: ## Собрать DEV контейнеры
	@echo "$(GREEN)Building DEV containers...$(RESET)"
	$(DOCKER_COMPOSE) -f docker-compose.dev.yml build --no-cache
	@echo "$(GREEN)✅ Build complete$(RESET)"

start-dev: ## Запустить DEV окружение
	@echo "$(GREEN)Starting DEV environment...$(RESET)"
	$(DOCKER_COMPOSE) -f docker-compose.dev.yml up -d
	@echo ""
	@echo "$(GREEN)✅ DEV started successfully!$(RESET)"
	@echo ""
	@echo "$(YELLOW)Access points:$(RESET)"
	@echo "  • Application: https://dev.discountmum.co.uk"
	@echo ""
	@echo "$(YELLOW)Useful commands:$(RESET)"
	@echo "  • make logs-dev      - View logs"
	@echo "  • make ps            - Show containers status"

stop-dev: ## Остановить DEV окружение
	@echo "$(GREEN)Stopping DEV environment...$(RESET)"
	$(DOCKER_COMPOSE) -f docker-compose.dev.yml down
	@echo "$(GREEN)✅ DEV stopped$(RESET)"

restart-dev: ## Перезапустить DEV окружение
	@echo "$(GREEN)Restarting DEV environment...$(RESET)"
	$(DOCKER_COMPOSE) -f docker-compose.dev.yml restart
	@echo "$(GREEN)✅ DEV restarted$(RESET)"

logs-dev: ## Логи DEV окружения
	$(DOCKER_COMPOSE) -f docker-compose.dev.yml logs -f

install-dev: ## Установить зависимости DEV
	@echo "$(GREEN)Installing dependencies...$(RESET)"
	$(DOCKER_COMPOSE) -f docker-compose.dev.yml exec -T php-fpm composer install --no-dev --optimize-autoloader
	@echo "$(GREEN)✅ Dependencies installed$(RESET)"

key-dev: ## Генерировать APP_KEY для DEV
	@echo "$(GREEN)Generating APP_KEY...$(RESET)"
	$(DOCKER_COMPOSE) -f docker-compose.dev.yml exec -T php-fpm php artisan key:generate
	@echo "$(GREEN)✅ APP_KEY generated$(RESET)"

migrate-dev: ## Запустить миграции DEV
	@echo "$(GREEN)Running migrations...$(RESET)"
	$(DOCKER_COMPOSE) -f docker-compose.dev.yml exec -T php-fpm php artisan migrate --force
	@echo "$(GREEN)✅ Migrations complete$(RESET)"

seed-dev: ## Запустить сиды DEV
	@echo "$(GREEN)Running seeders...$(RESET)"
	$(DOCKER_COMPOSE) -f docker-compose.dev.yml exec -T php-fpm php artisan db:seed
	@echo "$(GREEN)✅ Seeding complete$(RESET)"

migrate-fresh-dev: ## Fresh migration + seed DEV
	@echo "$(YELLOW)⚠️  This will DROP all tables!$(RESET)"
	@echo "$(YELLOW)Press Ctrl+C to cancel, or wait 5 seconds...$(RESET)"
	@sleep 5
	$(DOCKER_COMPOSE) -f docker-compose.dev.yml exec -T php-fpm php artisan migrate:fresh --seed --force
	@echo "$(GREEN)✅ Database reset complete$(RESET)"

optimize-dev: ## Оптимизация кэша DEV
	@echo "$(GREEN)Optimizing...$(RESET)"
	$(DOCKER_COMPOSE) -f docker-compose.dev.yml exec -T php-fpm php artisan config:cache
	$(DOCKER_COMPOSE) -f docker-compose.dev.yml exec -T php-fpm php artisan route:clear
	$(DOCKER_COMPOSE) -f docker-compose.dev.yml exec -T php-fpm php artisan route:cache
	$(DOCKER_COMPOSE) -f docker-compose.dev.yml exec -T php-fpm php artisan view:cache
	@echo "$(GREEN)✅ Optimization complete$(RESET)"

enable-ssl-nginx: ## Включить полную SSL nginx конфигурацию
	@echo "$(GREEN)Enabling full SSL nginx config...$(RESET)"
	@echo "$(YELLOW)Updating nginx to use SSL configuration...$(RESET)"
	$(DOCKER_COMPOSE) -f docker-compose.dev.yml stop nginx
	$(DOCKER_COMPOSE) -f docker-compose.dev.yml rm -f nginx
	@echo "$(YELLOW)Updating docker-compose.dev.yml to mount SSL config...$(RESET)"
	sed -i.bak 's|default.conf.bootstrap:/etc/nginx/conf.d/default.conf|default.conf:/etc/nginx/conf.d/default.conf|g' docker-compose.dev.yml
	$(DOCKER_COMPOSE) -f docker-compose.dev.yml up -d nginx
	@echo "$(GREEN)✅ SSL config enabled$(RESET)"

certbot-init: ## Получить SSL сертификат Let's Encrypt для DEV
	@echo "$(GREEN)Obtaining SSL certificate...$(RESET)"
	@echo "$(YELLOW)Make sure dev.discountmum.co.uk points to this server!$(RESET)"
	$(DOCKER_COMPOSE) -f docker-compose.dev.yml run --rm --entrypoint certbot certbot certonly \
		--webroot \
		--webroot-path=/var/www/certbot \
		--email admin@discountmum.co.uk \
		--agree-tos \
		--no-eff-email \
		-d dev.discountmum.co.uk
	@echo "$(GREEN)✅ Certificate obtained$(RESET)"
	@echo "$(YELLOW)Now enable SSL config: make enable-ssl-nginx$(RESET)"

certbot-renew: ## Обновить SSL сертификат
	@echo "$(GREEN)Renewing SSL certificate...$(RESET)"
	$(DOCKER_COMPOSE) -f docker-compose.dev.yml run --rm certbot renew
	$(DOCKER_COMPOSE) -f docker-compose.dev.yml restart nginx
	@echo "$(GREEN)✅ Certificate renewed$(RESET)"

deploy-dev: ## Полный деплой на DEV (pull + build + migrate + optimize)
	@echo "$(GREEN)Deploying to DEV...$(RESET)"
	git pull origin main
	make build-dev
	make start-dev
	sleep 10
	make migrate-dev
	make optimize-dev
	@echo "$(GREEN)✅ Deploy complete!$(RESET)"

##@ Общие команды

ps: ## Показать запущенные контейнеры
	@echo "$(GREEN)Coupon Containers:$(RESET)"
	@docker ps --filter "name=coupon-" --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"

clean: ## Удалить stopped контейнеры и unused images
	@echo "$(GREEN)Cleaning up...$(RESET)"
	docker container prune -f
	docker image prune -f
	@echo "$(GREEN)✅ Cleanup complete$(RESET)"

clean-volumes: ## Удалить volumes (ОСТОРОЖНО! Потеряете данные БД)
	@echo "$(YELLOW)⚠️  This will delete ALL data in MySQL and Redis!$(RESET)"
	@read -p "Are you sure? [y/N] " -n 1 -r; \
	echo; \
	if [[ $$REPLY =~ ^[Yy]$$ ]]; then \
		$(DOCKER_COMPOSE) -f docker-compose.local.yml down -v; \
		echo "$(GREEN)✅ Volumes removed$(RESET)"; \
	else \
		echo "$(YELLOW)Cancelled$(RESET)"; \
	fi

stats: ## Показать статистику контейнеров
	docker stats --no-stream --format "table {{.Name}}\t{{.CPUPerc}}\t{{.MemUsage}}"

##@ PROD окружение (discountmum.co.uk)

prod-setup: ## Первоначальная настройка PROD окружения
	@echo "$(GREEN)Setting up PRODUCTION environment...$(RESET)"
	@if [ ! -f src/.env ]; then \
		cp src/.env.example src/.env; \
		echo "$(GREEN)✅ .env file created$(RESET)"; \
		echo "$(YELLOW)⚠️  Edit src/.env and set production values!$(RESET)"; \
	else \
		echo "$(YELLOW)⚠️  .env file already exists$(RESET)"; \
	fi
	@echo "$(GREEN)✅ PROD setup complete!$(RESET)"
	@echo ""
	@echo "$(YELLOW)Next steps:$(RESET)"
	@echo "  1. Edit src/.env with production values"
	@echo "  2. Generate passwords: openssl rand -base64 32"
	@echo "  3. Set SESSION_DOMAIN= (empty for IP access)"
	@echo "  4. Set SESSION_SECURE_COOKIE=false (until SSL is ready)"
	@echo "  5. Run: make deploy-prod"
	@echo ""

deploy-prod: ## Деплой PROD (build + up + init)
	@echo "$(GREEN)Deploying PRODUCTION environment...$(RESET)"
	$(DOCKER_COMPOSE) -f docker-compose.prod.yml build
	$(DOCKER_COMPOSE) -f docker-compose.prod.yml up -d
	@echo "$(GREEN)Waiting for MySQL to be healthy...$(RESET)"
	@sleep 10
	@echo "$(GREEN)Initializing application...$(RESET)"
	@echo "$(YELLOW)Fixing file permissions...$(RESET)"
	$(DOCKER_COMPOSE) -f docker-compose.prod.yml exec -T -u root php-fpm bash -c "chown -R www-data:www-data /var/www/src"
	@echo "$(YELLOW)Cleaning vendor directory...$(RESET)"
	$(DOCKER_COMPOSE) -f docker-compose.prod.yml exec -T -u root php-fpm bash -c "cd /var/www/src && rm -rf vendor && mkdir -p vendor && chown -R www-data:www-data vendor"
	@echo "$(YELLOW)Installing production dependencies...$(RESET)"
	$(DOCKER_COMPOSE) -f docker-compose.prod.yml exec -T php-fpm bash -c "cd /var/www/src && composer install --no-dev --optimize-autoloader --no-interaction"
	$(DOCKER_COMPOSE) -f docker-compose.prod.yml exec -T php-fpm php artisan key:generate --force
	$(DOCKER_COMPOSE) -f docker-compose.prod.yml exec -T php-fpm php artisan migrate --force
	@echo "$(YELLOW)Building frontend assets (this may take a few minutes)...$(RESET)"
	$(DOCKER_COMPOSE) -f docker-compose.prod.yml exec -T php-fpm bash -c "cd /var/www/src && npm install && npm run build"
	@echo "$(YELLOW)Optimizing Laravel cache...$(RESET)"
	$(DOCKER_COMPOSE) -f docker-compose.prod.yml exec -T php-fpm php artisan config:cache
	$(DOCKER_COMPOSE) -f docker-compose.prod.yml exec -T php-fpm php artisan view:cache
	@echo "$(YELLOW)Note: Skipping route:cache due to Laravel 12 compatibility issue$(RESET)"
	@echo ""
	@echo "$(GREEN)✅ PRODUCTION deployed successfully!$(RESET)"
	@echo "$(YELLOW)Access your site at: http://YOUR_SERVER_IP$(RESET)"
	@echo ""

start-prod: ## Запустить PROD окружение
	@echo "$(GREEN)Starting PRODUCTION environment...$(RESET)"
	$(DOCKER_COMPOSE) -f docker-compose.prod.yml up -d
	@echo "$(GREEN)✅ PRODUCTION started$(RESET)"

stop-prod: ## Остановить PROD окружение
	@echo "$(GREEN)Stopping PRODUCTION environment...$(RESET)"
	$(DOCKER_COMPOSE) -f docker-compose.prod.yml stop
	@echo "$(GREEN)✅ PRODUCTION stopped$(RESET)"

restart-prod: ## Перезапустить PROD окружение
	@echo "$(GREEN)Restarting PRODUCTION environment...$(RESET)"
	$(DOCKER_COMPOSE) -f docker-compose.prod.yml restart
	@echo "$(GREEN)✅ PRODUCTION restarted$(RESET)"

logs-prod: ## Показать логи PROD
	$(DOCKER_COMPOSE) -f docker-compose.prod.yml logs -f

ps-prod: ## Показать статус PROD контейнеров
	$(DOCKER_COMPOSE) -f docker-compose.prod.yml ps

shell-prod: ## Зайти в PHP-FPM контейнер PROD
	$(DOCKER_COMPOSE) -f docker-compose.prod.yml exec php-fpm bash

optimize-prod: ## Оптимизация кэша PROD
	@echo "$(GREEN)Optimizing PRODUCTION cache...$(RESET)"
	$(DOCKER_COMPOSE) -f docker-compose.prod.yml exec -T php-fpm php artisan config:cache
	$(DOCKER_COMPOSE) -f docker-compose.prod.yml exec -T php-fpm php artisan route:cache
	$(DOCKER_COMPOSE) -f docker-compose.prod.yml exec -T php-fpm php artisan view:cache
	$(DOCKER_COMPOSE) -f docker-compose.prod.yml exec -T php-fpm php artisan event:cache
	@echo "$(GREEN)✅ Cache optimized$(RESET)"

clear-cache-prod: ## Очистить кэш PROD
	@echo "$(GREEN)Clearing PRODUCTION cache...$(RESET)"
	$(DOCKER_COMPOSE) -f docker-compose.prod.yml exec -T php-fpm php artisan config:clear
	$(DOCKER_COMPOSE) -f docker-compose.prod.yml exec -T php-fpm php artisan route:clear
	$(DOCKER_COMPOSE) -f docker-compose.prod.yml exec -T php-fpm php artisan view:clear
	$(DOCKER_COMPOSE) -f docker-compose.prod.yml exec -T php-fpm php artisan cache:clear
	@echo "$(GREEN)✅ Cache cleared$(RESET)"

update-prod: ## Обновить код на PROD (git pull + rebuild)
	@echo "$(GREEN)Updating PRODUCTION environment...$(RESET)"
	git pull origin main
	$(DOCKER_COMPOSE) -f docker-compose.prod.yml build
	$(DOCKER_COMPOSE) -f docker-compose.prod.yml up -d
	$(DOCKER_COMPOSE) -f docker-compose.prod.yml exec -T -u root php-fpm bash -c "chown -R www-data:www-data /var/www/src"
	$(DOCKER_COMPOSE) -f docker-compose.prod.yml exec -T -u root php-fpm bash -c "cd /var/www/src && rm -rf vendor && mkdir -p vendor && chown -R www-data:www-data vendor"
	$(DOCKER_COMPOSE) -f docker-compose.prod.yml exec -T php-fpm bash -c "cd /var/www/src && composer install --no-dev --optimize-autoloader --no-interaction"
	$(DOCKER_COMPOSE) -f docker-compose.prod.yml exec -T php-fpm php artisan migrate --force
	$(DOCKER_COMPOSE) -f docker-compose.prod.yml exec -T php-fpm bash -c "cd /var/www/src && npm install && npm run build"
	@make optimize-prod
	$(DOCKER_COMPOSE) -f docker-compose.prod.yml restart
	@echo "$(GREEN)✅ PRODUCTION updated$(RESET)"

seed-prod: ## ⚠️ ОПАСНО: Заполнить базу данных PROD (может удалить данные!)
	@echo "$(RED)⚠️  WARNING: This will TRUNCATE tables and DELETE data!$(RESET)"
	@echo "$(RED)⚠️  Use only for INITIAL setup, NOT for updates!$(RESET)"
	@echo "$(YELLOW)For updates, use specific seeders with updateOrCreate$(RESET)"
	@read -p "Are you sure you want to continue? (yes/no): " confirm; \
	if [ "$$confirm" != "yes" ]; then \
		echo "$(GREEN)Cancelled$(RESET)"; \
		exit 1; \
	fi
	$(DOCKER_COMPOSE) -f docker-compose.prod.yml exec -T php-fpm php artisan db:seed --force
	@echo "$(GREEN)✅ Database seeded$(RESET)"

seed-centers-prod: ## Заполнить только справочник тест-центров PROD (безопасно)
	@echo "$(GREEN)Seeding test centers reference data on PRODUCTION...$(RESET)"
	$(DOCKER_COMPOSE) -f docker-compose.prod.yml exec -T php-fpm php artisan db:seed --class=CenterTableSeeder --force
	@echo "$(GREEN)✅ Test centers seeded$(RESET)"

seed-phones-prod: ## Заполнить телефоны test_centres PROD (безопасно, только UPDATE)
	@echo "$(GREEN)Seeding phone numbers for test centres on PRODUCTION...$(RESET)"
	$(DOCKER_COMPOSE) -f docker-compose.prod.yml exec -T php-fpm php artisan db:seed --class=TestCentrePhoneSeeder --force
	@echo "$(GREEN)✅ Phone numbers seeded$(RESET)"
backup-db-prod: ## Backup базы данных PROD
	@echo "$(GREEN)Creating database backup...$(RESET)"
	$(DOCKER_COMPOSE) -f docker-compose.prod.yml exec mysql \
		mysqldump -u root -p$$MYSQL_ROOT_PASSWORD coupon_prod > backup_prod_$(shell date +%Y%m%d_%H%M%S).sql
	@echo "$(GREEN)✅ Backup created: backup_prod_$(shell date +%Y%m%d_%H%M%S).sql$(RESET)"

ssl-prod: ## Получить SSL сертификат (Let's Encrypt)
	@echo "$(YELLOW)⚠️  Убедитесь что DNS настроен и указывает на ваш сервер!$(RESET)"
	@read -p "Domain name (e.g., discountmum.co.uk): " domain; \
	read -p "Email for Let's Encrypt: " email; \
	$(DOCKER_COMPOSE) -f docker-compose.prod.yml exec certbot \
		certbot certonly --webroot \
		-w /var/www/certbot \
		-d $$domain \
		-d www.$$domain \
		--email $$email \
		--agree-tos \
		--no-eff-email
	@echo "$(GREEN)✅ SSL certificate obtained!$(RESET)"
	@echo "$(YELLOW)Next steps:$(RESET)"
	@echo "  1. Update src/.env: APP_URL=https://$$domain"
	@echo "  2. Update src/.env: SESSION_DOMAIN=.$$domain"
	@echo "  3. Update src/.env: SESSION_SECURE_COOKIE=true"
	@echo "  4. Run: make clear-cache-prod"
	@echo "  5. Run: make restart-prod"

##@ DEV команды (удаленный сервер)



restart-dev: ## Перезапустить DEV окружение
	@echo "$(GREEN)Restarting DEV environment...$(RESET)"
	$(DOCKER_COMPOSE) -f docker-compose.dev.yml restart
	@echo "$(GREEN)✅ DEV restarted$(RESET)"

logs-dev: ## Логи DEV окружения
	$(DOCKER_COMPOSE) -f docker-compose.dev.yml logs -f

install-dev: ## Установить зависимости DEV
	@echo "$(GREEN)Installing dependencies...$(RESET)"
	$(DOCKER_COMPOSE) -f docker-compose.dev.yml exec -T php-fpm composer install --no-dev --optimize-autoloader
	@echo "$(GREEN)✅ Dependencies installed$(RESET)"

key-dev: ## Генерировать APP_KEY для DEV
	@echo "$(GREEN)Generating APP_KEY...$(RESET)"
	$(DOCKER_COMPOSE) -f docker-compose.dev.yml exec -T php-fpm php artisan key:generate
	@echo "$(GREEN)✅ APP_KEY generated$(RESET)"

migrate-dev: ## Запустить миграции DEV
	@echo "$(GREEN)Running migrations...$(RESET)"
	$(DOCKER_COMPOSE) -f docker-compose.dev.yml exec -T php-fpm php artisan migrate --force
	@echo "$(GREEN)✅ Migrations complete$(RESET)"

seed-dev: ## Запустить сиды DEV
	@echo "$(GREEN)Running seeders...$(RESET)"
	$(DOCKER_COMPOSE) -f docker-compose.dev.yml exec -T php-fpm php artisan db:seed
	@echo "$(GREEN)✅ Seeding complete$(RESET)"

migrate-fresh-dev: ## Fresh migration + seed DEV
	@echo "$(YELLOW)⚠️  This will DROP all tables!$(RESET)"
	@echo "$(YELLOW)Press Ctrl+C to cancel, or wait 5 seconds...$(RESET)"
	@sleep 5
	$(DOCKER_COMPOSE) -f docker-compose.dev.yml exec -T php-fpm php artisan migrate:fresh --seed --force
	@echo "$(GREEN)✅ Database reset complete$(RESET)"

optimize-dev: ## Оптимизация кэша DEV
	@echo "$(GREEN)Optimizing...$(RESET)"
	$(DOCKER_COMPOSE) -f docker-compose.dev.yml exec -T php-fpm php artisan config:cache
	$(DOCKER_COMPOSE) -f docker-compose.dev.yml exec -T php-fpm php artisan route:clear
	$(DOCKER_COMPOSE) -f docker-compose.dev.yml exec -T php-fpm php artisan route:cache
	$(DOCKER_COMPOSE) -f docker-compose.dev.yml exec -T php-fpm php artisan view:cache
	@echo "$(GREEN)✅ Optimization complete$(RESET)"

enable-ssl-nginx: ## Включить полную SSL nginx конфигурацию
	@echo "$(GREEN)Enabling full SSL nginx config...$(RESET)"
	@echo "$(YELLOW)Updating nginx to use SSL configuration...$(RESET)"
	$(DOCKER_COMPOSE) -f docker-compose.dev.yml stop nginx
	$(DOCKER_COMPOSE) -f docker-compose.dev.yml rm -f nginx
	@echo "$(YELLOW)Updating docker-compose.dev.yml to mount SSL config...$(RESET)"
	sed -i.bak 's|default.conf.bootstrap:/etc/nginx/conf.d/default.conf|default.conf:/etc/nginx/conf.d/default.conf|g' docker-compose.dev.yml
	$(DOCKER_COMPOSE) -f docker-compose.dev.yml up -d nginx
	@echo "$(GREEN)✅ SSL config enabled$(RESET)"

certbot-init: ## Получить SSL сертификат Let's Encrypt для DEV
	@echo "$(GREEN)Obtaining SSL certificate...$(RESET)"
	@echo "$(YELLOW)Make sure dev.discountmum.co.uk points to this server!$(RESET)"
	$(DOCKER_COMPOSE) -f docker-compose.dev.yml run --rm --entrypoint certbot certbot certonly \
		--webroot \
		--webroot-path=/var/www/certbot \
		--email admin@discountmum.co.uk \
		--agree-tos \
		--no-eff-email \
		-d dev.discountmum.co.uk
	@echo "$(GREEN)✅ Certificate obtained$(RESET)"
	@echo "$(YELLOW)Now enable SSL config: make enable-ssl-nginx$(RESET)"

certbot-renew: ## Обновить SSL сертификат
	@echo "$(GREEN)Renewing SSL certificate...$(RESET)"
	$(DOCKER_COMPOSE) -f docker-compose.dev.yml run --rm certbot renew
	$(DOCKER_COMPOSE) -f docker-compose.dev.yml restart nginx
	@echo "$(GREEN)✅ Certificate renewed$(RESET)"

deploy-dev: ## Полный деплой на DEV (pull + build + migrate + optimize)
	@echo "$(GREEN)Deploying to DEV...$(RESET)"
	git pull origin main
	make build-dev
	make start-dev
	sleep 10
	make migrate-dev
	make optimize-dev
	@echo "$(GREEN)✅ Deploy complete!$(RESET)"

##@ Общие команды

ps: ## Показать запущенные контейнеры
	@echo "$(GREEN)Coupon Containers:$(RESET)"
	@docker ps --filter "name=coupon-" --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"

clean: ## Удалить stopped контейнеры и unused images
	@echo "$(GREEN)Cleaning up...$(RESET)"
	docker container prune -f
	docker image prune -f
	@echo "$(GREEN)✅ Cleanup complete$(RESET)"

clean-volumes: ## Удалить volumes (ОСТОРОЖНО! Потеряете данные БД)
	@echo "$(YELLOW)⚠️  This will delete ALL data in MySQL and Redis!$(RESET)"
	@read -p "Are you sure? [y/N] " -n 1 -r; \
	echo; \
	if [[ $$REPLY =~ ^[Yy]$$ ]]; then \
		$(DOCKER_COMPOSE) -f docker-compose.local.yml down -v; \
		echo "$(GREEN)✅ Volumes removed$(RESET)"; \
	else \
		echo "$(YELLOW)Cancelled$(RESET)"; \
	fi

stats: ## Показать статистику контейнеров
	docker stats --no-stream --format "table {{.Name}}\t{{.CPUPerc}}\t{{.MemUsage}}"
