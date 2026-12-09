# wp-bike-workshop

A local WordPress site for a bike workshop, built on a Twenty Twenty-Five child block theme with Home, Services, and Contact pages in Gutenberg.
It runs pinned WordPress 7.1.5, MariaDB 11.4.9, and WP-CLI 2.12 in Docker, without WooCommerce or other plugins.

## Prerequisites

- Docker with Docker Compose.
- `make`.

## Commands

| Command | What it does |
| --- | --- |
| `make setup` | Starts the containers, then installs and configures the site. Safe to run again. |
| `make up` | Starts the existing site and waits until the database and web server are healthy. |
| `make stop` | Stops the containers and keeps the database and files. |

The database lives in the Docker volume `wp-bike-workshop_database`, and the WordPress files live in `./wordpress`.
`make stop` followed by `make up` keeps both.
The site is published only on `127.0.0.1:8099`, so only one project can use the port at a time.

## Local site

- Site: <http://localhost:8099/>
- Admin: <http://localhost:8099/wp-admin/>
- User: `bike-admin`
- Password: `bike-local-admin`
- Email: `admin@example.test`

These credentials are for local use only.

## What `make setup` does

The first complete run installs WordPress, activates the `bike-workshop` theme, sets **Post name** permalinks, creates the Home, Services, and Contact pages from `content/`, and makes Home the front page.
It then records that the initial setup is complete.

A later run:

- creates only the starter pages that are missing, and never updates, publishes, renames, or trashes an existing page;
- keeps theme, permalink, **Settings > Reading**, and user changes made after the first complete run;
- finishes a Home repair that an earlier run started, by making the recreated Home the front page.

If a run is interrupted after the WordPress install, for example by a stopped container or a cancelled command, the next run continues from where it stopped.
Two failures need your action first, because every retry stops at the same point until you fix them: a [Home conflict](#home-conflict) and [an initial install that cannot be resumed](#an-initial-install-that-cannot-be-resumed).
Follow the steps in those sections, then run `make setup` again.

## Navigation and permalinks

The header links point to `/`, `/services/`, and `/contact/`.
They require **Post name** permalinks and the page slugs `home`, `services`, and `contact`.
Setup sets **Post name** once and then keeps your choice.

Under **Plain** permalinks, or after a starter slug is renamed, the links no longer reach the pages.
For example, under **Plain**, `/services/` returns HTTP 200 but shows the front page instead of Services.
`/` reaches the front page under every permalink setting.

To fix it, select **Post name** in **Settings > Permalinks**, or edit the header links in the Site Editor.

## Recovering from problems

### After a failed `make setup`

Run `make setup` again until it succeeds before you change **Settings > Reading**.
A Home repair that is still pending makes Home the front page again and overrides a Reading change made in between.

### A trashed starter page

If Home, Services, or Contact is in the trash, the next `make setup` creates a new page with the same slug, so the navigation keeps working.
The trashed page's edits are not shown on the new page.

To keep those edits, restore the page from the trash before you run `make setup`.
If setup has already created the replacement, the restored page comes back as a draft.
Trash or delete the replacement first, then publish the restored page.

### Home conflict

Setup makes Home the front page only when exactly one published top-level page has the slug `home`.
Otherwise it stops with a non-zero exit, lists every top-level page with slug `home` as `ID<TAB>status`, and prints:

```text
Setup stopped in Compose project 'wp-bike-workshop': the front page cannot be assigned: exactly one published root-level page with slug 'home' is required.
No page, Reading setting, or setup flag was changed. Leave exactly one such page published, then run make setup again.
```

To fix it, keep exactly one published top-level page with slug `home`, for example by publishing the draft or trashing the extra page, then run `make setup` again.
Setup never publishes, renames, or trashes a page on its own.

### An initial install that cannot be resumed

If the first install stopped partway, `make setup` may be unable to finish it safely.
This happens when the database has WordPress tables but no site URL, or when the site exists but the `bike-admin` administrator is missing before the setup is complete.
In that case `make setup` exits non-zero, shows the original WordPress or WP-CLI error first, and names the Compose project, for example:

```text
Setup stopped in Compose project 'wp-bike-workshop': the initial WordPress install is incomplete and cannot be resumed safely: user 'bike-admin' is missing or is not an administrator.
```

Setup never resets the database, drops tables, or deletes volumes or files.
Recovery is your decision.
If nothing in that database must be kept, remove the project's containers and database volume, then run setup again:

```sh
docker compose down -v
make setup
```

`docker compose down -v` permanently deletes the site's database, including all pages, settings, and users.
It does not delete `./wordpress`.

### An interrupted first `make up`

On the first start, the WordPress image copies its core files into an empty `./wordpress`.
If that copy is interrupted, later starts do not complete it.
Move the incomplete `./wordpress` aside, for example to `./wordpress.incomplete`, then run `make setup` again.
This behavior comes from reading the image's entrypoint script; an interrupted copy was not reproduced.
