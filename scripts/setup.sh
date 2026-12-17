#!/bin/sh
set -eu

project=${BIKE_WORKSHOP_PROJECT:-wp-bike-workshop}

stop_setup() {
	echo "Setup stopped in Compose project '$project': $1" >&2
	echo "$2" >&2
	exit 1
}

# Slug filters (--name, --post_name__in) hide drafts, so root-level pages and synced patterns are listed in full and filtered here.
root_pages() {
	wp post list --post_type=page --post_parent=0 --post_status=any --posts_per_page=-1 --fields=ID,post_name,post_status --format=csv
}

synced_patterns() {
	wp post list --post_type=wp_block --post_status=any --posts_per_page=-1 --fields=ID,post_name,post_status --format=csv
}

pick() {
	echo "$1" | awk -F, -v slug="$2" -v status="${3:-}" '$2 == slug && (status == "" || $3 == status) { print $1 }'
}

create_page() {
	wp post create "/content/$1.html" --post_type=page --post_status=publish --post_name="$1" --post_title="$2" --porcelain
}

select_home() {
	pages=$(root_pages)
	home_id=$(pick "$pages" home publish)
	case $home_id in
	'' | *[!0-9]*)
		echo "Root-level pages with slug 'home' (ID, status):" >&2
		echo "$pages" | awk -F, '$2 == "home" { print $1 "\t" $3; n++ } END { if (!n) print "none" }' >&2
		stop_setup "the front page cannot be assigned: exactly one published root-level page with slug 'home' is required." \
			"No page, Reading setting, or setup flag was changed. Leave exactly one such page published, then run make setup again."
		;;
	esac
}

wp core install \
	--url=http://localhost:8099 \
	--title="Bike Workshop" \
	--admin_user=bike-admin \
	--admin_password=bike-local-admin \
	--admin_email=admin@example.test \
	--skip-email \
	|| stop_setup "the WordPress install failed (see the error above). If it says database tables are unavailable, the initial install is incomplete and cannot be resumed safely." \
		"Setup itself performed no reset or deletion in '$project'."

# `wp option get` fails the same way for an absent option and a failed read, so the setup state is read with SQL.
prefix=$(wp db prefix)
setup_state=$(wp db query --skip-column-names \
	"SELECT option_name FROM ${prefix}options WHERE option_name IN ('bike_workshop_setup_complete', 'bike_workshop_front_page_pending')") \
	|| stop_setup "the setup state could not be read (see the error above)." \
		"No page, theme, permalink, Reading setting, or setup flag was changed."

complete=
pending=
for option in $setup_state; do
	case $option in
	bike_workshop_setup_complete) complete=1 ;;
	bike_workshop_front_page_pending) pending=1 ;;
	esac
done

if [ -z "$complete" ]; then
	roles=$(wp user get bike-admin --field=roles) || roles=
	echo "$roles" | tr ', ' '\n\n' | grep -qx administrator \
		|| stop_setup "the initial WordPress install is incomplete and cannot be resumed safely: user 'bike-admin' is missing or is not an administrator." \
			"Nothing was reset or deleted: the database and ./wordpress of '$project' were left unchanged."
fi

# After the admin check, so an unresumable install stays untouched.
sh /scripts/plugins.sh

# The footer and the Contact seed render this pattern; a trashed one counts as missing.
patterns=$(synced_patterns)
if [ -z "$(pick "$patterns" bw-contact)" ]; then
	wp post create /content/contact-block.html --post_type=wp_block --post_status=publish --post_name=bw-contact --post_title="Workshop contact" --porcelain
fi

# The flag goes first so that a Home created by an interrupted run is still assigned on the retry.
pages=$(root_pages)
if [ -z "$(pick "$pages" home)" ]; then
	wp option update bike_workshop_front_page_pending 1
	pending=1
	create_page home Home
fi

front_page_due=
if [ -z "$complete" ] || [ -n "$pending" ]; then
	front_page_due=1
	# A Home conflict must stop setup before it seeds any other starter page.
	select_home
fi

[ -n "$(pick "$pages" services)" ] || create_page services Services
[ -n "$(pick "$pages" contact)" ] || create_page contact Contact
[ -n "$(pick "$pages" seasonal-tune-up)" ] || create_page seasonal-tune-up "Seasonal tune-up"

if [ -z "$complete" ]; then
	wp theme activate bike-workshop
	wp rewrite structure '/%postname%/'
fi

if [ -n "$front_page_due" ]; then
	select_home
	wp option update page_on_front "$home_id"
	wp option update show_on_front page
	if [ -n "$pending" ]; then
		wp option delete bike_workshop_front_page_pending
	fi
fi

if [ -z "$complete" ]; then
	wp option update bike_workshop_setup_complete 1
fi
