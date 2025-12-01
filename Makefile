# Docker Services:
#   up - Start services (use: make up [service...] or make up MODE=prod, ARGS="--build" for options)
#   down - Stop services (use: make down [service...] or make down MODE=prod, ARGS="--volumes" for options)
#   build - Build containers (use: make build [service...] or make build MODE=prod)
#   logs - View logs (use: make logs [service] or make logs SERVICE=backend, MODE=prod for production)
#   restart - Restart services (use: make restart [service...] or make restart MODE=prod)
#   shell - Open shell in container (use: make shell [service] or make shell SERVICE=gateway, MODE=prod, default: backend)
#   ps - Show running containers (use MODE=prod for production)
#
# Convenience Aliases (Development):
#   dev-up - Alias: Start development environment
#   dev-down - Alias: Stop development environment
#   dev-build - Alias: Build development containers
#   dev-logs - Alias: View development logs
#   dev-restart - Alias: Restart development services
#   dev-shell - Alias: Open shell in backend container
#   dev-ps - Alias: Show running development containers
#   backend-shell - Alias: Open shell in backend container
#   gateway-shell - Alias: Open shell in gateway container
#   mongo-shell - Open MongoDB shell
#
# Convenience Aliases (Production):
#   prod-up - Alias: Start production environment
#   prod-down - Alias: Stop production environment
#   prod-build - Alias: Build production containers
#   prod-logs - Alias: View production logs
#   prod-restart - Alias: Restart production services
#   prod-ps - Alias: Show running production containers
#
# Backend:
#   backend-build - Build backend TypeScript
#   backend-install - Install backend dependencies
#   backend-type-check - Type check backend code
#   backend-dev - Run backend in development mode (local, not Docker)
#
# Database:
#   db-reset - Reset MongoDB database (WARNING: deletes all data)
#   db-backup - Backup MongoDB database
#
# Cleanup:
#   clean - Remove containers and networks (both dev and prod)
#   clean-all - Remove containers, networks, volumes, and images
#   clean-volumes - Remove all volumes
#
# Utilities:
#   status - Alias for ps
#   health - Check service health
#
# Help:
#   help - Display this help message

.PHONY: up down build logs restart shell ps \
        dev-up dev-down dev-build dev-logs dev-restart dev-shell dev-ps \
        prod-up prod-down prod-build prod-logs prod-restart prod-ps \
        backend-shell gateway-shell mongo-shell \
        backend-build backend-install backend-type-check backend-dev \
        db-reset db-backup \
        clean clean-all clean-volumes \
        status health help

# Default mode is development
MODE ?= dev
SERVICE ?= backend
ARGS ?=

# Docker compose file selection based on mode
ifeq ($(MODE),prod)
    COMPOSE_FILE := docker/compose.production.yaml
else
    COMPOSE_FILE := docker/compose.development.yaml
endif

# Docker compose command
DOCKER_COMPOSE := docker compose -f $(COMPOSE_FILE) --env-file .env

# ==================== Docker Services ====================

up:
	$(DOCKER_COMPOSE) up -d $(ARGS)

down:
	$(DOCKER_COMPOSE) down $(ARGS)

build:
	$(DOCKER_COMPOSE) build $(ARGS)

logs:
	$(DOCKER_COMPOSE) logs -f $(SERVICE)

restart:
	$(DOCKER_COMPOSE) restart $(ARGS)

shell:
	$(DOCKER_COMPOSE) exec $(SERVICE) sh

ps:
	$(DOCKER_COMPOSE) ps

# ==================== Development Aliases ====================

dev-up:
	@$(MAKE) up MODE=dev ARGS="--build"

dev-down:
	@$(MAKE) down MODE=dev

dev-build:
	@$(MAKE) build MODE=dev

dev-logs:
	@$(MAKE) logs MODE=dev SERVICE=$(SERVICE)

dev-restart:
	@$(MAKE) restart MODE=dev

dev-shell:
	@$(MAKE) shell MODE=dev SERVICE=backend

dev-ps:
	@$(MAKE) ps MODE=dev

backend-shell:
	@$(MAKE) shell MODE=dev SERVICE=backend

gateway-shell:
	@$(MAKE) shell MODE=dev SERVICE=gateway

mongo-shell:
	@. ./.env && docker compose -f docker/compose.development.yaml --env-file .env exec mongo mongosh -u $$MONGO_INITDB_ROOT_USERNAME -p $$MONGO_INITDB_ROOT_PASSWORD

# ==================== Production Aliases ====================

prod-up:
	@$(MAKE) up MODE=prod ARGS="--build"

prod-down:
	@$(MAKE) down MODE=prod

prod-build:
	@$(MAKE) build MODE=prod

prod-logs:
	@$(MAKE) logs MODE=prod SERVICE=$(SERVICE)

prod-restart:
	@$(MAKE) restart MODE=prod

prod-ps:
	@$(MAKE) ps MODE=prod

# ==================== Backend Commands ====================

backend-build:
	cd backend && npm run build

backend-install:
	cd backend && npm install

backend-type-check:
	cd backend && npm run type-check

backend-dev:
	cd backend && npm run dev

# ==================== Database Commands ====================

db-reset:
	@echo "WARNING: This will delete all data in the database!"
	@read -p "Are you sure? [y/N] " confirm && [ "$$confirm" = "y" ] || exit 1
	$(DOCKER_COMPOSE) down -v
	$(DOCKER_COMPOSE) up -d

db-backup:
	@mkdir -p backups
	@. ./.env && docker compose -f $(COMPOSE_FILE) --env-file .env exec mongo mongodump --authenticationDatabase admin -u $$MONGO_INITDB_ROOT_USERNAME -p $$MONGO_INITDB_ROOT_PASSWORD --archive=/tmp/backup.archive
	@. ./.env && docker compose -f $(COMPOSE_FILE) --env-file .env cp mongo:/tmp/backup.archive ./backups/backup-$$(date +%Y%m%d-%H%M%S).archive
	@echo "Backup saved to backups/"

# ==================== Cleanup ====================

clean:
	docker compose -f docker/compose.development.yaml --env-file .env down --remove-orphans
	docker compose -f docker/compose.production.yaml --env-file .env down --remove-orphans

clean-all:
	docker compose -f docker/compose.development.yaml --env-file .env down --volumes --rmi all --remove-orphans
	docker compose -f docker/compose.production.yaml --env-file .env down --volumes --rmi all --remove-orphans

clean-volumes:
	docker compose -f docker/compose.development.yaml --env-file .env down -v
	docker compose -f docker/compose.production.yaml --env-file .env down -v

# ==================== Utilities ====================

status:
	@$(MAKE) ps

health:
	@echo "Checking Gateway health..."
	@curl -s http://localhost:5921/health || echo "Gateway not responding"
	@echo ""
	@echo "Checking Backend health via Gateway..."
	@curl -s http://localhost:5921/api/health || echo "Backend not responding"
	@echo ""

# ==================== Help ====================

help:
	@echo "Usage: make [target] [MODE=dev|prod] [SERVICE=name] [ARGS=options]"
	@echo ""
	@echo "Available targets:"
	@echo ""
	@echo "Docker Services:"
	@echo "  up           - Start services"
	@echo "  down         - Stop services"
	@echo "  build        - Build containers"
	@echo "  logs         - View logs"
	@echo "  restart      - Restart services"
	@echo "  shell        - Open shell in container"
	@echo "  ps           - Show running containers"
	@echo ""
	@echo "Development:"
	@echo "  dev-up       - Start development environment"
	@echo "  dev-down     - Stop development environment"
	@echo "  dev-build    - Build development containers"
	@echo "  dev-logs     - View development logs"
	@echo "  dev-restart  - Restart development services"
	@echo "  dev-shell    - Open shell in backend container"
	@echo "  dev-ps       - Show development containers"
	@echo ""
	@echo "Production:"
	@echo "  prod-up      - Start production environment"
	@echo "  prod-down    - Stop production environment"
	@echo "  prod-build   - Build production containers"
	@echo "  prod-logs    - View production logs"
	@echo "  prod-restart - Restart production services"
	@echo "  prod-ps      - Show production containers"
	@echo ""
	@echo "Shells:"
	@echo "  backend-shell  - Open shell in backend"
	@echo "  gateway-shell  - Open shell in gateway"
	@echo "  mongo-shell    - Open MongoDB shell"
	@echo ""
	@echo "Backend:"
	@echo "  backend-build      - Build TypeScript"
	@echo "  backend-install    - Install dependencies"
	@echo "  backend-type-check - Type check code"
	@echo "  backend-dev        - Run locally"
	@echo ""
	@echo "Database:"
	@echo "  db-reset   - Reset database (deletes data)"
	@echo "  db-backup  - Backup database"
	@echo ""
	@echo "Cleanup:"
	@echo "  clean         - Remove containers and networks"
	@echo "  clean-all     - Remove everything including images"
	@echo "  clean-volumes - Remove all volumes"
	@echo ""
	@echo "Utilities:"
	@echo "  status - Show container status"
	@echo "  health - Check service health"
	@echo "  help   - Show this help"
