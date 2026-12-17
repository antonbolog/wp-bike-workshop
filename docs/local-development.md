# Local development

See the [README](../README.md) for the quick start and local login.

## Data storage and port

The database lives in the Docker volume `wp-bike-workshop_database`, and the WordPress files live in `./wordpress`.
`make stop` followed by `make up` keeps both.
The site is published only on `127.0.0.1:8099`, so only one project can use the port at a time.

## What `make setup` does

The first complete run installs WordPress, installs and activates [Advanced Custom Fields](#advanced-custom-fields), activates the `bike-workshop` theme, sets **Post name** permalinks, creates the Home, Services, Contact, and Seasonal tune-up pages from `content/`, and makes Home the front page.
The new Services page links to the Seasonal tune-up page at `/seasonal-tune-up/`.
[Seasonal tune-up](seasonal-tune-up.md) explains that page's price and duration fields and how to check them as an Editor.
It also creates the **Workshop contact** synced pattern that the footer and the Contact page show; [Workshop contact block](contact-block.md) explains how an Editor changes the phone number.
It then records that the initial setup is complete.

A later run:

- creates only the starter pages that are missing, and never updates, publishes, renames, or trashes an existing page;
- creates the **Workshop contact** pattern only when no pattern with the slug `bw-contact` exists outside the Trash, and never changes an existing one;
- keeps theme, permalink, **Settings > Reading**, and user changes made after the first complete run;
- finishes a Home repair that an earlier run started, by making the recreated Home the front page.

On a site set up before the Seasonal tune-up page existed, the next `make setup` creates that page but does not add the link to the existing Services page.
To add it once by hand, follow [Existing sites: add the Services link](seasonal-tune-up.md#existing-sites-add-the-services-link).

On a site set up before the Workshop contact block existed, the next `make setup` creates the pattern and the footer shows it, but the existing Contact page keeps its own phone paragraph.
To connect it once by hand, follow [Existing sites: add the block to Contact](contact-block.md#existing-sites-add-the-block-to-contact).

### Advanced Custom Fields

`make setup` and `make update` read the ACF version and its official package URL from the managed-plugin list in `scripts/plugins.sh`; adding a managed plugin is one more line in that list.
`make setup` applies it as follows:

| ACF before `make setup` | Result |
| --- | --- |
| Missing | Installs 6.8.13.1 and activates it. |
| 6.8.13.1, active | Nothing changes. |
| Installed but inactive | Activates it, so a deactivated ACF comes back on every run. |
| Another version | Keeps that version, without upgrading or downgrading it, and activates it. |

To compare the installed version with the pin, run this read-only check:

```sh
docker compose run --rm cli wp plugin get advanced-custom-fields --field=version
```

The first run that installs ACF downloads it from the official ACF server and needs network access.
Before installing, the download must be a zip archive whose plugin folder and version match the list entry; after installing, the installed version must match too.
If the download fails or the package does not match, `make setup` stops before installing the plugin; if the installed version does not match, it stops before activating it.
Either way the message names the plugin, the expected value, and what it found, and no page has been created yet; fix the cause or go online, then run it again.

If a run is interrupted after the WordPress install, for example by a stopped container or a cancelled command, the next run continues from where it stopped.
Two failures need your action first, because every retry stops at the same point until you fix them: a [Home conflict](#home-conflict) and [an initial install that cannot be resumed](#an-initial-install-that-cannot-be-resumed).
Follow the steps in those sections, then run `make setup` again.

## Updating WordPress and ACF

### Version pins

| Component | Pin | Current version |
| --- | --- | --- |
| WordPress core | The `wordpress` image tag in `compose.yaml` | 7.2 (`wordpress:7.2.0-php8.4-apache`) |
| ACF | The managed-plugin list in `scripts/plugins.sh` | 6.8.13.1 |
| MariaDB | The `db` image tag in `compose.yaml` | 11.4.9 |
| WP-CLI | The `cli` image tag in `compose.yaml` | 2.12 (`wordpress:cli-2.12.0-php8.4`) |

### Which command to run

| Command | Use it when | What it does to `./wordpress` and the database |
| --- | --- | --- |
| `make up` | You only want the site running. | Starts the containers. It does not upgrade the files in `./wordpress`, because the image copies its core files only into an empty `./wordpress`. |
| `make setup` | The site is new, or setup has not finished yet. | Installs the site, or finishes and repairs it as described in [What `make setup` does](#what-make-setup-does). It installs a missing managed plugin but keeps an installed plugin at its current version. |
| `make update` | You pulled a new WordPress image tag or a new managed-plugin version, and the site is already set up. | Upgrades an existing site's core files, database, and managed plugins to the pins, and keeps any version that is newer than a pin. |

### What `make update` does

`make update` first starts the stack, then reads the target core version from the running WordPress image.
It then runs three steps in order, and a failed step stops the run before the next one:

1. If the installed core is older than the target, it upgrades the files in `./wordpress` to the target version, downloading it from WordPress.org.
   An equal or newer core, such as a nightly build, is kept.
2. It runs the WordPress database upgrade, which reports that the database is already at the latest version when there is nothing to do.
3. For each managed plugin, it installs a missing plugin and upgrades an older one to the pinned version, downloading the package from the ACF download host (`connect.advancedcustomfields.com`).
   It keeps a newer version, and activates the plugin if it is inactive.
   Before installing, the package must pass the same checks as in [Advanced Custom Fields](#advanced-custom-fields).

All three steps run with other plugins and themes not loaded, so a plugin that does not work with the new core cannot block the update.
Existing pages, page fields, the active theme, and unmanaged plugins such as Akismet and Hello Dolly are left alone.
Core and plugin upgrades need network access.
A second `make update` changes nothing.

After updating, check **Plugins** in the admin and open the [Seasonal tune-up page](http://localhost:8099/seasonal-tune-up/).

### Resuming a partial update

If `make update` stops partway, for example because a download failed, it exits non-zero and shows the error, for example `Error: Download failed.` from a core download.
The steps that ran before it are kept, and the later steps did not run.
Fix the cause, for example by going online, then run `make update` again.
The rerun skips a core upgrade that already finished, then runs the remaining steps.

### A site that is not installed

On a site that was never set up, `make update` stops with a non-zero exit and this message:

```text
WordPress is not installed. Run make setup first.
```

It installs and activates nothing.
WP-CLI may print a PHP warning about `HTTP_HOST` just before that message; it comes from WordPress itself and can be ignored.
Run `make setup` to install the site; it already applies the pinned versions.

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

If Home, Services, Contact, or Seasonal tune-up is in the trash, the next `make setup` creates a new page with the same slug, so the navigation and the Services link keep working.
The trashed page's edits are not shown on the new page.

To keep those edits, restore the page from the trash before you run `make setup`.
If setup has already created the replacement, the restored page comes back as a draft.
Trash or delete the replacement first, then publish the restored page.

### A missing or duplicated Workshop contact pattern

If the footer or the Contact page lost the workshop phone and email, or the two show different numbers, follow [Recovering the pattern](contact-block.md#recovering-the-pattern).
`make setup` only recreates a missing pattern; restoring the original or reconnecting Contact is a manual step.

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
If the copy is interrupted after either `index.php` or `wp-includes/version.php` is present, later starts skip the copy.
Move the incomplete `./wordpress` aside, for example to `./wordpress.incomplete`, then run `make setup` again.
This behavior comes from reading the image's entrypoint script; an interrupted copy was not reproduced.
