# Everything runs inside the app container: never PHP or Composer on the host.
# `just` lists the recipes. Arguments follow the recipe: `just console debug:router`.

set positional-arguments

dc := "docker compose --project-directory . --env-file .env.docker -f docker/compose/dev/docker-compose.yml"

# In the CI (GitLab sets CI=true) the job container already is the PHP environment
exec := if env("CI", "") == "true" { "" } else { dc + " exec --user www-data app" }
console := exec + " php bin/console"

project := `grep -E '^COMPOSE_PROJECT_NAME=' .env.docker 2>/dev/null | tail -n1 | cut -d= -f2 | tr -d '\r' || true`

[private]
default:
    @{{ just_executable() }} --list --unsorted

# First setup: .env.docker, ports, image, dependencies, database
[group('containers')]
init:
    #!/usr/bin/env bash
    set -euo pipefail
    if [ ! -f .env.docker ]; then
        sed -e "s/^USER_ID=.*/USER_ID=$(id -u)/" -e "s/^GROUP_ID=.*/GROUP_ID=$(id -g)/" .env.docker.dist > .env.docker
        echo ".env.docker created from .env.docker.dist"
    fi
    # A new just reads the .env.docker that may just have been created
    {{ just_executable() }} ports
    {{ just_executable() }} build
    {{ dc }} up -d --wait
    {{ just_executable() }} install
    {{ just_executable() }} db-migrate
    {{ just_executable() }} up

# Derive a unique host port for PostgreSQL from COMPOSE_PROJECT_NAME
[group('containers')]
ports:
    #!/usr/bin/env bash
    set -euo pipefail
    project="$(grep -E '^COMPOSE_PROJECT_NAME=' .env.docker | tail -n1 | cut -d= -f2 | tr -d '\r')"
    port=$((15000 + $(printf '%s' "$project" | cksum | awk '{print $1 % 200}')))
    sed -i.bak -e "s/^DB_HOST_PORT=.*/DB_HOST_PORT=$port/" .env.docker && rm -f .env.docker.bak
    echo "DB_HOST_PORT=$port"

# Start the containers
[group('containers')]
up:
    {{ dc }} up -d
    @echo "App:     https://{{ project }}.dev.localhost/admin"
    @echo "Adminer: https://{{ project }}-adminer.dev.localhost"
    @echo "Mailpit: https://{{ project }}-mailpit.dev.localhost"

# Stop the containers
[group('containers')]
down:
    {{ dc }} down

# Restart the containers
[group('containers')]
restart:
    {{ dc }} restart

# Not through Compose: Compose builds with buildx bake, which refuses some project paths
# with an accent on macOS ("--allow=fs.read=…"). Same image name as in the compose file.
[doc('Build the PHP image')]
[group('containers')]
build *args:
    docker build -f docker/app/Dockerfile -t {{ project }}-app --build-arg USER_ID=$(id -u) --build-arg GROUP_ID=$(id -g) "$@" .

# Rebuild the PHP image from fresh base images and restart
[group('containers')]
rebuild: (build "--pull")
    {{ dc }} up -d --force-recreate

# Stop the containers and delete their volumes (database included)
[group('containers')]
destroy:
    {{ dc }} down -v --remove-orphans

# Follow the logs of a service
[group('containers')]
logs service="app":
    {{ dc }} logs -f "$1"

# Shell in the app container
[group('containers')]
shell:
    {{ dc }} exec --user www-data app bash

# Install the dependencies
[group('application')]
install:
    {{ exec }} composer install

# Update the dependencies
[group('application')]
update:
    {{ exec }} composer update

# Composer: just composer require foo/bar
[group('application')]
composer *args:
    {{ exec }} composer "$@"

# bin/console: just console debug:router
[group('application')]
console *args:
    {{ console }} "$@"

# Run the migrations
[group('application')]
db-migrate:
    {{ console }} doctrine:migrations:migrate --no-interaction --allow-no-migration

# Recreate the database
[group('application')]
db-reset:
    {{ console }} doctrine:database:drop --force --if-exists
    {{ console }} doctrine:database:create
    {{ just_executable() }} db-migrate

# Create a back-office account: just user admin@example.com [ROLE_ADMIN]
[group('application')]
user email role="ROLE_SUPER_ADMIN":
    {{ console }} core:user:create "$1" --role="$2"

# The tests: just test --filter=MyTest
[group('checks')]
test *args:
    {{ exec }} php vendor/bin/phpunit "$@"

# --no-check-publish: create-project removes name and description, which only a published package needs
[doc('Composer validation, YAML, Twig, the container and the mapping')]
[group('checks')]
lint:
    {{ exec }} composer validate --strict --no-check-publish
    {{ console }} lint:yaml config translations --parse-tags
    {{ console }} lint:twig templates
    {{ console }} lint:container
    {{ console }} doctrine:schema:validate --skip-sync

# Known vulnerabilities in the dependencies
[group('checks')]
audit:
    {{ exec }} composer audit

# Every check, as the CI does
[group('checks')]
qa: lint test audit
