# wp-bike-workshop

A local WordPress site for a bike workshop, built on a Twenty Twenty-Five child block theme with Home, Services, Contact, and Seasonal tune-up pages in Gutenberg.
It runs pinned WordPress 7.1.5, MariaDB 11.4.9, and WP-CLI 2.12 in Docker, without WooCommerce.
`make setup` installs Advanced Custom Fields (ACF) 6.8.12, the only plugin the site uses.

## Prerequisites

- Docker with Docker Compose.
- `make`.

## Quick start

From the repository root, run:

```sh
make setup
```

| Command | What it does |
| --- | --- |
| `make setup` | Starts the containers, then installs and configures the site. Safe to run again. |
| `make up` | Starts the existing site and waits until the database and web server are healthy. |
| `make stop` | Stops the containers and keeps the database and files. |

## Local site

- Site: <http://localhost:8099/>
- Admin: <http://localhost:8099/wp-admin/>
- User: `bike-admin`
- Password: `bike-local-admin`
- Email: `admin@example.test`

These credentials are for local use only.

Rerunning `make setup` preserves existing pages.

## Local development

- [Data storage and port](docs/local-development.md#data-storage-and-port)
- [Setup behavior](docs/local-development.md#what-make-setup-does)
- [Navigation and permalinks](docs/local-development.md#navigation-and-permalinks)
- [Troubleshooting and recovery](docs/local-development.md#recovering-from-problems)
- [Seasonal tune-up price and duration](docs/seasonal-tune-up.md)
