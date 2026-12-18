# Technical SEO checks

This page records the technical SEO checks for Jira WP-17 and their results on the local site.
See the [README](../README.md) for the quick start and [Local development](local-development.md) for what `make setup` does.

## Scope

- Date: 2026-12-18.
- Site: <http://localhost:8099/>, the local Docker site.
- Site state: an existing installation, checked as it stood before any `make setup` run.
  WordPress was already installed, so nothing was initialized for these checks.
- Requests: every HTTP check was made without cookies, as an anonymous visitor.
- Site data: WP-CLI reads only, through `docker compose run --rm cli wp <command>`.

## Runtime

Observed with WP-CLI:

| Component | Observed |
| --- | --- |
| WordPress core | 7.2 (database revision 64486) |
| Active plugins | Advanced Custom Fields 6.8.13.1 |
| Inactive plugins | Akismet 5.7.2, Hello Dolly 1.7.2 |
| Active theme | `bike-workshop` 1.0.0, child of Twenty Twenty-Five 1.5 |

Pins, for comparison only: the `wordpress:7.2.0-php8.4-apache` image tag in `compose.yaml` and ACF 6.8.13.1 in `scripts/plugins.sh`.
No plugin that changes SEO output is active, so the signals below come from WordPress core, the theme, and the stored options.

## Settings

| Option | Value | Meaning |
| --- | --- | --- |
| `blog_public` | `1` | **Settings > Reading > Search engine visibility** allows indexing, so WordPress adds no site-wide noindex. |
| `show_on_front` | `page` | The front page is a static page. |
| `page_on_front` | `4` | The Home page (ID 4) is the front page. |
| `permalink_structure` | `/%postname%/` | Pages use their slug as the URL. |
| `home`, `siteurl` | `http://localhost:8099` | All canonical and sitemap URLs use this origin. |

## robots.txt

<http://localhost:8099/robots.txt> returned `200` with `Content-Type: text/plain; charset=utf-8`.
No physical `robots.txt` exists in the document root, so WordPress generated the response.

```text
User-agent: *
Disallow: /wp-admin/
Allow: /wp-admin/admin-ajax.php

Sitemap: http://localhost:8099/wp-sitemap.xml
```

Verdict: pass.
It blocks only the admin area and points to the core sitemap.

## XML sitemap

<http://localhost:8099/wp-sitemap.xml> is the WordPress core sitemap index and returned `200`.
No physical sitemap file exists in the document root.

| Sub-sitemap | URLs listed |
| --- | --- |
| `wp-sitemap-posts-page-1.xml` | `/sample-page/`, `/`, `/services/`, `/contact/`, `/seasonal-tune-up/` |
| `wp-sitemap-posts-post-1.xml` | `/hello-world/` |
| `wp-sitemap-taxonomies-category-1.xml` | `/category/uncategorized/` |
| `wp-sitemap-users-1.xml` | `/author/bike-admin/` |

All four site pages are listed, and Home is listed as the site root `/`, not `/home/`.
The other listed URLs are public, but they are WordPress default content and an author archive; see [Findings](#findings).

## Pages

| Page | Status | Password set | HTTP | Canonical | Canonical matches | `robots` meta | `X-Robots-Tag` |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Home (ID 4) | `publish` | no | `200` | `http://localhost:8099/` | yes, the site root | `max-image-preview:large` | none |
| Services (ID 5) | `publish` | no | `200` | `http://localhost:8099/services/` | yes | `max-image-preview:large` | none |
| Contact (ID 6) | `publish` | no | `200` | `http://localhost:8099/contact/` | yes | `max-image-preview:large` | none |
| Seasonal tune-up (ID 9) | `publish` | no | `200` | `http://localhost:8099/seasonal-tune-up/` | yes | `max-image-preview:large` | none |

Each page has exactly one canonical link and one `robots` meta tag, and none shows the password form.
`max-image-preview:large` is the WordPress default for a site that allows indexing; it is not a noindex directive.
Alternative URLs redirect to the canonical URL with `301`: `/home/` and `/?page_id=4` go to `/`, and `/?p=5` goes to `/services/`.

Verdict: pass for all four pages.

## Findings

1. WordPress default content is public and in the sitemap.
   Evidence: the post `hello-world` (ID 1) and the page `sample-page` (ID 2) are published, return `200`, have self-referencing canonicals and no noindex, and are listed in the sitemap together with the `Uncategorized` category archive.
   Impact: placeholder pages would be indexed on a public site and compete with the real pages.
   Recommendation: in a follow-up ticket, trash the default post and page on the site, and decide whether the posts and category sitemaps are needed at all.
   `scripts/setup.sh` must not trash content, so this is a manual or separately approved step.
2. The users sitemap lists the administrator's author archive.
   Evidence: `wp-sitemap-users-1.xml` lists `/author/bike-admin/`, which returns `200`; `bike-admin` is the administrator account.
   Impact: the archive only repeats the default `hello-world` post, and the sitemap publishes the administrator's author slug.
   Recommendation: in a follow-up ticket, remove the users sitemap and disable or redirect author archives in the theme.
3. Note, not an issue locally: every canonical, sitemap, and `robots.txt` URL uses `http://localhost:8099`, which is correct for this site.
   A deployed copy must set `home` and `siteurl` to its public HTTPS origin, or every canonical would point to localhost.

## Public demo

Not applicable.
No public demo is deployed, as the project owner confirmed, so no public indexing check was run.

## Checks performed

The checks ran in this order against the running stack, after `make up` and before any `make setup` run.

1. `docker compose run --rm cli wp core is-installed` confirmed that WordPress was installed.
2. `docker compose run --rm cli wp core version --extra` read the core version.
3. `docker compose run --rm cli wp plugin list --fields=name,status,version` and `docker compose run --rm cli wp theme list --fields=name,status,version` read plugins and themes.
4. `docker compose run --rm cli wp option get <option>` read `blog_public`, `show_on_front`, `page_on_front`, `permalink_structure`, `home`, and `siteurl`.
5. This query read each page's status and whether a password is set, without reading the password:
   `docker compose run --rm cli wp db query "SELECT ID, post_name, post_status, post_parent, IF(post_password<>'','yes','no') AS password_set FROM wp_posts WHERE post_type='page' AND post_name IN ('home','services','contact','seasonal-tune-up')"`.
6. A directory listing checked that `wordpress/robots.txt`, `wordpress/sitemap.xml`, and `wordpress/wp-sitemap.xml` do not exist.
7. `curl` without cookies fetched `/robots.txt`, `/wp-sitemap.xml`, and the four sub-sitemaps, and the `<loc>` entries were listed.
8. `curl` without cookies fetched `/`, `/services/`, `/contact/`, and `/seasonal-tune-up/`, saving response headers and HTML.
9. The headers were searched for `X-Robots-Tag`, and the HTML for `rel="canonical"`, `<meta name="robots">`, and the password form.
10. `curl` fetched `/home/`, `/?page_id=4`, `/?p=5`, `/hello-world/`, `/sample-page/`, `/author/bike-admin/`, and `/category/uncategorized/` to record redirects and status codes.
11. WP-CLI read the status of the `hello-world` post and the `sample-page` page, and the role of the `bike-admin` user.

## Setup validation

After the checks above, `make setup` ran twice, and both runs exited with `0`.

- The first run created the missing **Workshop contact** synced pattern (`bw-contact`, ID 10).
  The site was set up before that pattern existed, as [Workshop contact block](contact-block.md) describes for existing sites.
  It changed no page, option, or plugin.
- The second run changed nothing: page, pattern, option, and plugin state was identical before and after it.

After both runs, `/robots.txt`, `/wp-sitemap.xml`, and the pages sitemap returned the same content as before setup.
The four pages still returned `200` with the same canonical and `robots` meta values and no `X-Robots-Tag`.
The pattern does not appear in the sitemap, so setup changed none of the results above.
