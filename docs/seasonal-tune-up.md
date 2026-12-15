# Seasonal tune-up

The Seasonal tune-up page at `/seasonal-tune-up/` shows a price and a duration that an Editor sets through two Advanced Custom Fields (ACF) fields.
See the [README](../README.md) for the quick start and [Local development](local-development.md) for what `make setup` does.

## Field group

The field group is defined in code, in `themes/bike-workshop/functions.php`, and is versioned in Git with the theme.
It is registered on ACF's `acf/include_fields` hook, so it is not stored in the database, is not listed in **ACF > Field Groups**, and cannot be edited there.
To change a field, edit `functions.php`.

| Label | Field name | Type | Limits | Unit shown in the editor |
| --- | --- | --- | --- | --- |
| Price | `tune_up_price_eur` | Number | Optional, whole number, at least 1 | `EUR` |
| Duration | `tune_up_duration_min` | Number | Optional, whole number of minutes, at least 1 (instructions: "In minutes") | `min` |

The group keys are `group_bw_seasonal_tune_up`, `field_bw_tune_up_price_eur`, and `field_bw_tune_up_duration_min`.
The fields appear only on the edit screen of a top-level page with the slug `seasonal-tune-up`, in any status except trash.
No page ID is hard-coded, so the same code works on every local site.
With no such page, for example while it is in the trash, the group is not registered and no edit screen shows it.

## What the page shows

After the page content, the page shows a details section with one row per saved field:

| Field | Saved value | Shown as |
| --- | --- | --- |
| Price | `55` | `55 EUR` |
| Duration | `45` | `45 min` |
| Duration | `60` | `1 h` |
| Duration | `90` | `1 h 30 min` |

- An empty field has no row.
  With both fields empty there is no details section, and the page content is still shown.
- A stored value that is not a positive whole number, for example `0`, `-5`, `1.5`, or text, counts as empty.
  ACF rejects such values when you update a published page, but it skips validation on drafts.
- On a password-protected page, a visitor who has not entered the password sees only WordPress's password form, without the price or duration.
  After entering the password, the visitor sees the page content and the details once.
- The section appears once, inside the Post Content block of the page template that carries the class `bw-primary-content` (`themes/bike-workshop/templates/page.html`).
  Other Post Content blocks, for example inside a Query Loop that lists the same page, never show it.
- Only this page shows the section; Home, Services, Contact, and any other page do not.
- The storefront reads the saved values directly, so the section keeps working when ACF is deactivated.
  The fields come back on the edit screen when ACF is active again; the next `make setup` reactivates it.

The section's HTML is a `div` with the class `bw-tune-up-details` that holds a definition list:

```html
<div class="bw-tune-up-details"><dl><dt>Price</dt><dd>55 EUR</dd><dt>Duration</dt><dd>1 h 30 min</dd></dl></div>
```

## Create a local Editor

`make setup` creates only the `bike-admin` administrator.
To check the workflow as an Editor, create a local Editor from the repository root:

```sh
docker compose run --rm cli wp user create tune-editor tune-editor@example.test --role=editor --user_pass=tune-local-editor
```

This user and password are for local use only.

## Editor walkthrough

Sign in at <http://localhost:8099/wp-admin/> as `tune-editor` with the password `tune-local-editor`.
The admin menu has no **ACF** item, because only administrators manage ACF.

1. Open **Pages**, then **Seasonal tune-up**.
   Below the content, the **Seasonal tune-up** panel shows **Price** with `EUR` and **Duration** with `min` and the instructions "In minutes".
   If the panel is collapsed, expand it at the bottom of the editor.
   The edit screens of Home, Services, and Contact show neither field.
2. Enter `55` in **Price** and `45` in **Duration**, then click **Save**.
   The editor shows "Page updated.".
3. Open <http://localhost:8099/seasonal-tune-up/> in a private browser window.
   After the page content, it shows **Price** `55 EUR` and **Duration** `45 min`.
4. Change **Duration** to `60` and save: the page shows `1 h`.
   Change it to `90` and save: the page shows `1 h 30 min`.
5. Change **Price** to `60` and save: the page shows `60 EUR`.
6. Clear **Duration** and save: the Duration row disappears, and the Price row stays.
7. Clear **Price** as well and save: the details section disappears, and the page content is still shown.
8. Enter `0` in **Price** and click **Save**.
   ACF rejects it with "Value must be equal to or higher than 1", and the saved value does not change.
9. Enter **Price** `55` and **Duration** `90`, and save.
   The page shows `55 EUR` and `1 h 30 min`.
10. Optional, password protection: in the page settings, click the status **Published**, select **Password protected**, enter a password, and save.
    In a new private window, the page shows "Protected: Seasonal tune-up" and the password form, without the price or duration.
    After you enter the password, it shows the page content and `55 EUR` and `1 h 30 min` once.
    Clear **Password protected** and save to make the page public again.

## Existing sites: add the Services link

A Services page created by `make setup` after this feature already links to `/seasonal-tune-up/`.
On a site set up earlier, `make setup` creates the Seasonal tune-up page but never changes the existing Services page.
Add the link once, by hand, as an Editor or administrator:

1. Open **Pages**, then **Services**.
2. Open the editor's options menu (**⋮** at the top right) and choose **Code editor**.
3. Find the line `<!-- wp:buttons -->` that starts the **Book a service** button.
   Directly above it, paste:

   ```html
   <!-- wp:paragraph -->
   <p>Getting your bike ready for the season? See the <a href="/seasonal-tune-up/">Seasonal tune-up</a>.</p>
   <!-- /wp:paragraph -->
   ```

   If your Services page has no **Book a service** button, paste it at the end instead.
4. Choose **Exit code editor**, then click **Save**.

<http://localhost:8099/services/> now links to the Seasonal tune-up page with the same link as a new site, and the rest of your Services content is unchanged.

## Limits

- **Slug coupling.** The fields, the details section, and the Services link all depend on a top-level page with the slug `seasonal-tune-up`.
  If you change its slug or give it a parent page, the fields disappear from its edit screen, the details disappear from the storefront, and `/seasonal-tune-up/` no longer reaches it.
  If the page is missing or trashed, the next `make setup` creates a new one with that slug, without the saved price and duration.
- **Customized page template.** The details show only inside the Post Content block marked `bw-primary-content`.
  If you customize the **Pages** template in the Site Editor, keep that block's **Additional CSS class(es)** value `bw-primary-content`, or the details disappear.
  A template you create for this page alone, such as **Page: Seasonal tune-up**, needs the same class on its Post Content block.
- **Other pages.** Values saved on another page with the same field names are never shown.
