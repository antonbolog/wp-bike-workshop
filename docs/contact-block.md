# Workshop contact block

The workshop phone number and email live in one synced pattern, **Workshop contact**.
The footer on every page and the Contact page show that pattern, so an Editor changes the number once and both places follow.

## How it is connected

`make setup` creates the synced pattern from `content/contact-block.html` when no pattern with the slug `bw-contact` exists, unless it is in the Trash.
It never changes, publishes, renames, or trashes an existing pattern, and it never changes an existing Contact page.

The theme registers a helper pattern, `bike-workshop/contact`, that points to the published `bw-contact` pattern.
The places that show the block reference it in two ways:

| Place | Stored reference | Shows |
| --- | --- | --- |
| Footer (theme file `parts/footer.html`) | `<!-- wp:pattern {"slug":"bike-workshop/contact"} /-->` | Whichever pattern is published with the slug `bw-contact`. |
| Contact page in the slug form: created by `make setup` and never saved, or saved before the editor converted the block | The same `wp:pattern` block | The same as the footer. |
| Contact page in the ID form: saved after the editor converted the block, for example after the [existing-site step](#existing-sites-add-the-block-to-contact) | `<!-- wp:block {"ref":N,...} /-->` with the pattern's numeric ID N | Always the pattern with the ID N, whatever its slug. |

When the editor opens a page with the `wp:pattern` block, or when you leave the code editor after pasting it, the editor replaces it with the synced block of the published `bw-contact` pattern.
That replacement is not an edit by itself: **Save** stays disabled, and the stored page keeps the slug form until it is saved with another change.
A save after the replacement stores the ID form; a save before the replacement finishes stores the slug form.
The stored markup, not the editor view, decides which form a page has; [Check the current state](#check-the-current-state) shows how to read it.
In normal use both forms show the same pattern.

## Editor walkthrough

Use a local Editor, created as described in [Create a local Editor](seasonal-tune-up.md#create-a-local-editor), and sign in at <http://localhost:8099/wp-admin/>.
Editors have no **Patterns** item in the admin menu.

1. Open the pattern in one of two ways:
   - Open **Pages**, then **Contact**, select the contact block, and choose **Edit original** in the block toolbar.
   - Open <http://localhost:8099/wp-admin/edit.php?post_type=wp_block>, or search for "Patterns" in the command palette (**Ctrl+K** or **⌘K**), then open **Workshop contact**.
2. Change the phone number in the link text, for example to `+1 555 0199`, in the [phone number format](#phone-number-format).
   Leave the number a link; you do not need to change the link URL, because the site builds it from the visible number.
3. Click **Save**.
4. Open <http://localhost:8099/contact/> and any other page in a private browser window.
   The Contact page and the footer of every page show the new number.
5. Check that the number is still a link in both places, on the Contact page and in the footer.
   A number that is not a link, or that does not match the format, cannot be tapped to call.

## Phone number format

Write the phone number as an international number: a leading `+`, then 7 to 15 digits, which may be separated by spaces, `-`, `.`, or parentheses.

| Visible number | Accepted | Link URL on the site |
| --- | --- | --- |
| `+1 555 0100` | yes | `tel:+15550100` |
| `+1 (555) 010-0199` | yes | `tel:+15550100199` |
| `+1.555.0199` | yes | `tel:+15550199` |
| `555 0199` | no, it has no `+` | none |
| `+1 555 01OO` | no, it has letters | none |
| `+1 555 0199 ext 2` | no, it has an extension | none |
| `Call us`, or empty | no | none |

What the site guarantees:

- Every existing `tel:` link in the **Workshop contact** pattern gets its URL from its visible number, in the footer and on the Contact page, so a stale or mistyped URL never dials.
- When the visible number is not accepted, the site removes the link URL, so the number can no longer be tapped to call, although it may keep the link color.

What it does not do:

- It does not turn an unlinked number back into a link; if the link was removed, select the number and add a link again with any `tel:` URL.
- It leaves a link whose URL was changed to another kind, such as `https:` or `mailto:`, as typed.
- It does not change `tel:` links outside the **Workshop contact** pattern, for example a phone link typed into another paragraph of a page.

An accepted number has the right shape, but the site cannot tell whether the number exists or whether a call connects.
The number from `make setup`, `+1 555 0100`, is a fictional placeholder; test a real number by calling it.

## Existing sites: add the block to Contact

A Contact page created by `make setup` after this feature already shows the block.
On a site set up earlier, `make setup` creates the **Workshop contact** pattern and the footer shows it, but the existing Contact page keeps its own phone paragraph.
Replace that paragraph once, by hand, as an Editor or administrator:

1. Open **Pages**, then **Contact**.
2. Open the editor's options menu (**⋮** at the top right) and choose **Code editor**.
3. Under the **Get in touch** heading, find the paragraph that starts with `<!-- wp:paragraph -->` and holds `Phone:`, and replace the whole paragraph, from `<!-- wp:paragraph -->` to `<!-- /wp:paragraph -->`, with:

   ```html
   <!-- wp:pattern {"slug":"bike-workshop/contact"} /-->
   ```

4. Choose **Exit code editor**.
5. Wait until the column shows the **Workshop contact** block with the phone number and email, then click **Save**.
   Saving earlier stores the slug form instead of the pattern's ID; the page still shows the block, and [Recovering the pattern](#recovering-the-pattern) then treats it as a slug-form page.

Instead of the code editor, you can delete the paragraph in the visual editor and insert **Workshop contact** from the block inserter, under **Patterns**, **My patterns**, then wait for it to show the phone number before you click **Save**.

<http://localhost:8099/contact/> now shows the same phone and email as the footer, and the rest of your Contact content is unchanged.

## Recovering the pattern

Here N is the pattern that was published as `bw-contact` before something happened to it.
What Contact shows depends on the form stored in the Contact page, as described in [How it is connected](#how-it-is-connected):

- A slug-form Contact page always shows the same as the footer: whichever pattern is published with the slug `bw-contact`.
- An ID-form Contact page shows the pattern with its stored ID, which is N, whatever its slug.

Both forms show the same pattern until N stops being the published `bw-contact`:

| What happened to N | Footer and slug-form Contact | ID-form Contact | Next `make setup` |
| --- | --- | --- | --- |
| Moved to the Trash | Empty | Empty | Creates a replacement, R, with the seed values; the footer and a slug-form Contact show R, and an ID-form Contact stays empty. |
| Deleted permanently | Empty | Empty | The same as moved to the Trash. |
| Switched to draft, pending, or private, or password-protected | Empty | Empty | Creates nothing; all stay empty until N is published without a password. |
| Slug changed while published (only possible with WP-CLI or the REST API) | Empty | Shows N | Creates R; the footer and a slug-form Contact show R's seed values, and an ID-form Contact shows N, so the site has two sources. |

### Check the current state

Run these from the repository root.
Patterns that are not in the Trash:

```sh
docker compose run --rm cli wp post list --post_type=wp_block --post_status=any --fields=ID,post_name,post_status
```

Patterns in the Trash:

```sh
docker compose run --rm cli wp post list --post_type=wp_block --post_status=trash --fields=ID,post_name,post_status
```

The first command never lists patterns in the Trash.
Editors see the Trash at <http://localhost:8099/wp-admin/edit.php?post_type=wp_block&post_status=trash>.

The form stored in the Contact page: find the ID of the page named `contact`, then print its stored markup.
The editor converts the slug form when it opens the page, so read the stored markup here, not in the code editor.

```sh
docker compose run --rm cli wp post list --post_type=page --fields=ID,post_name
docker compose run --rm cli wp post get <Contact ID> --field=post_content
```

A line with `<!-- wp:pattern {"slug":"bike-workshop/contact"} /-->` means the slug form; a line with `<!-- wp:block {"ref":N,...} /-->` means the ID form, and N is the original pattern.
With the slug form, N is the **Workshop contact** pattern that is in the Trash, unpublished, or under another slug.
A replacement R created by `make setup` has a higher ID than N and the seed number `+1 555 0100`.
In the Patterns and Trash lists both are titled **Workshop contact**, so tell them apart by post ID.
In the Patterns list, point at the title: the browser shows its link, which contains `post=<ID>`.
In the Trash list the title is not a link; point at the row's **Restore** action instead, and check that its link contains `post=<ID>` and `action=untrash` before you click it.

### Rule 1: restore the original when it still exists

Restoring N keeps its edited values, and the Contact page needs no edit in either form.

1. If `make setup` has already created R, move R to the Trash first: open <http://localhost:8099/wp-admin/edit.php?post_type=wp_block>, point at R's row, and choose **Trash**.
   This frees the slug `bw-contact` for N.
2. If N is in the Trash, open the Trash list above, find N's row by the post ID in its **Restore** link, and choose **Restore**.
   N comes back as a draft with its old ID; open it from the Patterns list, click **Publish**, and click **Publish** again in the panel that opens.
3. If N is published under another slug, the slug must be repaired from the repository root, because no WordPress screen shows the slug of a pattern; this is an operator task, not an Editor task:

   ```sh
   docker compose run --rm cli wp post update <N> --post_name=bw-contact
   ```

4. Run both commands from [Check the current state](#check-the-current-state).
   The first lists N as `bw-contact` and `publish`, and no other pattern whose slug starts with `bw-contact`; the second lists R, if one was created.
5. If the first command lists N as `bw-contact-2`, N was published while R was still published.
   Move R to the Trash as in step 1, then repair N's slug with the command in step 3.

### Rule 2: use the replacement when the original is gone

If N was deleted permanently, use R:

1. Run `make setup` if R does not exist yet; it creates R and does not change Contact.
2. Open R from the Patterns list, change it to the current phone and email (it starts with the seed values), and click **Save**.

The footer and a slug-form Contact page already show R and need no action.
An ID-form Contact page still stores N's ID and shows nothing, so connect it to R by hand:

3. Open **Pages**, then **Contact**, and remove the synced block that is no longer available.
4. Add the **Workshop contact** block in its place, as in [Existing sites: add the block to Contact](#existing-sites-add-the-block-to-contact), wait until it shows R's phone number, and click **Save**.

### Rule 3: never keep two published contact patterns

A second published contact pattern, such as an original restored as `bw-contact-2`, feeds an ID-form Contact page that stores its ID while the footer shows the other one.
The phone links follow the visible number only in the pattern published as `bw-contact`, so the other one keeps whatever link URL it has.
Leave exactly one published pattern with the slug `bw-contact`, and keep the other in the Trash.

### Rule 4: a pattern that is not published

If N is a draft, pending, private, or password-protected, publish it without a password.
`make setup` does not replace it while it exists outside the Trash.

## Limits

- **Published pattern only.** If the `bw-contact` pattern is a draft, pending, private, or password-protected, the footer and the Contact page show no contact block.
  `make setup` does not replace it while it exists outside the Trash; publish it without a password to bring the block back, as in [Rule 4](#rule-4-a-pattern-that-is-not-published).
- **Customized footer.** A footer template part customized in the Site Editor is stored in the database and does not pick up changes to `parts/footer.html`.
- **Phone links.** Only existing `tel:` links in the published `bw-contact` pattern follow the visible number; see [Phone number format](#phone-number-format).
