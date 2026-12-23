# Everything runs inside the app container: never PHP or Composer on the host.

DC = docker compose --project-directory . --env-file .env.docker -f docker/compose/dev/docker-compose.yml

# In the CI (GitLab sets CI=true) the job container already is the PHP environment
ifeq ($(CI),true)
	EXEC =
else
	EXEC = $(DC) exec --user www-data app
endif
COMPOSER = $(EXEC) composer
CONSOLE  = $(EXEC) php bin/console
BIN      = $(EXEC) php vendor/bin

COMPOSE_PROJECT_NAME := $(shell sh -c "grep -E '^COMPOSE_PROJECT_NAME=' .env.docker 2>/dev/null | tail -n1 | cut -d '=' -f2 | tr -d '\r'")

# The image is built by `docker build`, not by Compose: Compose builds through buildx bake, which
# refuses some project paths with an accent on macOS ("additional privileges requested:
# --allow=fs.read=…") and cannot be told otherwise. Same image name as in the compose file.
BUILD = docker build -f docker/app/Dockerfile -t $(COMPOSE_PROJECT_NAME)-app \
	--build-arg USER_ID=$$(id -u) --build-arg GROUP_ID=$$(id -g) .

.DEFAULT_GOAL := help
.PHONY: help init ports build up down restart rebuild destroy logs shell install update composer console \
	db-migrate db-reset user test lint audit qa

help: ## Show this help
	@grep -hE '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-12s\033[0m %s\n", $$1, $$2}'

# -----------------------------------------------------------------------------
# Containers
# -----------------------------------------------------------------------------

init: ## First setup: .env.docker, ports, images, dependencies, database
	@if [ ! -f .env.docker ]; then \
		sed -e "s/^USER_ID=.*/USER_ID=$$(id -u)/" -e "s/^GROUP_ID=.*/GROUP_ID=$$(id -g)/" .env.docker.dist > .env.docker; \
		echo ".env.docker created from .env.docker.dist"; \
	fi
	$(MAKE) ports
	$(MAKE) build
	$(DC) up -d --wait
	$(MAKE) install
	$(MAKE) db-migrate
	$(MAKE) up

ports: ## Derive a unique host port for PostgreSQL from COMPOSE_PROJECT_NAME
	@PROJECT="$$(grep -E '^COMPOSE_PROJECT_NAME=' .env.docker | tail -n1 | cut -d= -f2 | tr -d '\r')"; \
	SLOT=$$(printf '%s' "$$PROJECT" | cksum | awk '{print $$1 % 200}'); \
	sed -i.bak -e "s/^DB_HOST_PORT=.*/DB_HOST_PORT=$$((15000 + SLOT))/" .env.docker && rm -f .env.docker.bak; \
	echo "DB_HOST_PORT=$$((15000 + SLOT))"

up: ## Start the containers
	$(DC) up -d
	@echo "App:     https://$(COMPOSE_PROJECT_NAME).dev.localhost/admin"
	@echo "Adminer: https://$(COMPOSE_PROJECT_NAME)-adminer.dev.localhost"
	@echo "Mailpit: https://$(COMPOSE_PROJECT_NAME)-mailpit.dev.localhost"

down: ## Stop the containers
	$(DC) down

restart: ## Restart the containers
	$(DC) restart

build: ## Build the PHP image
	$(BUILD)

rebuild: ## Rebuild the PHP image from fresh base images and restart
	$(BUILD) --pull
	$(DC) up -d --force-recreate

destroy: ## Stop the containers and delete their volumes (database included)
	$(DC) down -v --remove-orphans

logs: ## Follow the logs (usage: make logs s=nginx)
	$(DC) logs -f $(or $(s),app)

shell: ## Shell in the app container
	$(DC) exec --user www-data app bash

# -----------------------------------------------------------------------------
# Application
# -----------------------------------------------------------------------------

install: ## Install the dependencies
	$(COMPOSER) install

update: ## Update the dependencies
	$(COMPOSER) update

composer: ## Composer (usage: make composer c='require foo/bar')
	$(COMPOSER) $(c)

console: ## bin/console (usage: make console c='debug:router')
	$(CONSOLE) $(c)

db-migrate: ## Run the migrations
	$(CONSOLE) doctrine:migrations:migrate --no-interaction --allow-no-migration

db-reset: ## Recreate the database
	$(CONSOLE) doctrine:database:drop --force --if-exists
	$(CONSOLE) doctrine:database:create
	$(MAKE) db-migrate

user: ## Create a back-office account (usage: make user email=admin@example.com role=ROLE_SUPER_ADMIN)
	$(CONSOLE) core:user:create $(email) --role=$(or $(role),ROLE_SUPER_ADMIN)

# -----------------------------------------------------------------------------
# Checks (the CI runs `make qa`)
# -----------------------------------------------------------------------------

test: ## The tests (usage: make test f='--filter=MyTest')
	$(BIN)/phpunit $(f)

lint: ## Composer validation, YAML, Twig, the container and the mapping
	$(COMPOSER) validate --strict
	$(CONSOLE) lint:yaml config translations --parse-tags
	$(CONSOLE) lint:twig templates
	$(CONSOLE) lint:container
	$(CONSOLE) doctrine:schema:validate --skip-sync

audit: ## Known vulnerabilities in the dependencies
	$(COMPOSER) audit

qa: lint test audit ## Every check, as the CI does
