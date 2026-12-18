# wp-bike-workshop

A local WordPress site for a bike workshop, built on a Twenty Twenty-Five child block theme with Home, Services, Contact, and Seasonal tune-up pages in Gutenberg.
It runs pinned WordPress 7.2, MariaDB 11.4.9, and WP-CLI 2.12 in Docker, without WooCommerce.
`make setup` installs Advanced Custom Fields (ACF) 6.8.13.1, the only plugin the site uses.
The workshop phone and email live in one shared block that the footer and the Contact page show, so an Editor changes them in one place.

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
| `make update` | Upgrades an existing site's WordPress core, database, and ACF to the project pins. Run it after pulling a new pin. |
| `make up` | Starts the existing site and waits until the database and web server are healthy. It does not upgrade WordPress. |
| `make stop` | Stops the containers and keeps the database and files. |

The `wordpress` image tag in `compose.yaml` pins WordPress core, and the managed-plugin list in `scripts/plugins.sh` pins ACF.
`make update` downloads core upgrades from WordPress.org and ACF from the ACF download host, so it needs network access.
If it stops partway, fix the cause and run it again; on a site that is not installed yet, run `make setup` first.
See [Updating WordPress and ACF](docs/local-development.md#updating-wordpress-and-acf).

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
- [Updating WordPress and ACF](docs/local-development.md#updating-wordpress-and-acf)
- [Navigation and permalinks](docs/local-development.md#navigation-and-permalinks)
- [Troubleshooting and recovery](docs/local-development.md#recovering-from-problems)
- [Seasonal tune-up price and duration](docs/seasonal-tune-up.md)
- [Workshop contact block](docs/contact-block.md)
- [Technical SEO checks](docs/technical-seo.md)
