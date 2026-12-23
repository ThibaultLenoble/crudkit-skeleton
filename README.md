# CrudKit skeleton

A blank Symfony 8.2 application with [crudkit/crudkit-bundle](https://packagist.org/packages/crudkit/crudkit-bundle) installed and configured: users and login, roles and permissions, two-factor authentication, password reset, the activity log and the back-office under `/admin`. No example resource: you add your own.

Requirements: Docker, and the shared Traefik of your machine (external network `traefik-public`). PHP and Composer run in the containers.

## Start a project

With Docker only, no PHP or Composer on your machine:

```bash
docker run --rm -it -u "$(id -u):$(id -g)" -v "$PWD":/app -w /app composer \
  create-project crudkit/crudkit-skeleton my-app --ignore-platform-reqs
cd my-app
```

- `-u` makes the files yours rather than root's.
- `--ignore-platform-reqs` is needed because the `composer` image lacks the `intl` and `pdo_pgsql` extensions; the project's own PHP container has them.

With PHP 8.5 and Composer on your machine:

```bash
composer create-project crudkit/crudkit-skeleton my-app
cd my-app
```

Then:

1. Copy `.env.docker.dist` to `.env.docker` and set `COMPOSE_PROJECT_NAME` (it names the containers and the hosts). `make init` creates the file if it is missing.
2. `make init`: images, dependencies, database and migrations.
3. `make user email=you@example.com`: the first account (super admin, password asked hidden).
4. Open `https://<COMPOSE_PROJECT_NAME>.dev.localhost/admin`.

E-mails (password reset, invitations) land in Mailpit: `https://<COMPOSE_PROJECT_NAME>-mailpit.dev.localhost`. The database is in Adminer: `https://<COMPOSE_PROJECT_NAME>-adminer.dev.localhost`.

## Add a resource

```bash
make console c='make:core:resource Product'
make console c='doctrine:migrations:diff'
make db-migrate
```

The maker writes the entity, its form, its resource definition, the translations and a functional test. See the [CrudKit README](https://github.com/ThibaultLenoble/crudkit-bundle) and its extension guide.

## Commands

`make help` lists them all. The main ones:

| Command | What it does |
| --- | --- |
| `make up` / `make down` | Start or stop the containers |
| `make shell` | Shell in the PHP container |
| `make console c='…'` | `bin/console` |
| `make composer c='…'` | Composer |
| `make db-migrate` / `make db-reset` | Run the migrations / recreate the database |
| `make qa` | Every check the CI runs: lint, tests, audit |

## Before production

- Set `APP_SECRET` through `bin/console secrets:set` or the environment, never in a committed file.
- Set `crud_kit.password_reset.from_email` and `MAILER_DSN`, or remove `password_reset` from `config/packages/crud_kit.yaml`.
- Set `brand.name` in `config/packages/crud_kit.yaml`.

## Licence

MIT
