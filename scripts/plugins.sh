#!/bin/sh
set -eu

# One managed plugin per line: slug, exact version, official package URL.
managed_plugins='
advanced-custom-fields 6.8.13.1 https://connect.advancedcustomfields.com/v2/plugins/download?p=acf&s=web&t=6.8.13.1
'

mode=${1:-setup}
case $mode in
setup | update) ;;
*)
	echo 'Usage: plugins.sh [update]' >&2
	exit 2
	;;
esac

# Without plugins and themes loaded, a plugin that is incompatible with the current core cannot block its own upgrade.
wp_bare() {
	wp "$@" --skip-plugins --skip-themes
}

fail() {
	echo "Managed plugin '$slug': $1" >&2
	exit 1
}

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

# A forced install clears whatever directory the archive names, so the archive is verified before anything is written.
install_package() {
	archive="$work/$slug.zip"
	echo "Downloading $slug $version from $package"
	php -r '
		$context = stream_context_create(["http" => ["timeout" => 120, "user_agent" => "wp-bike-workshop-setup"]]);
		if (!@copy($argv[1], $argv[2], $context)) {
			fwrite(STDERR, (error_get_last()["message"] ?? "unknown error") . PHP_EOL);
			exit(1);
		}
	' "$package" "$archive" \
		|| fail "the download from $package failed (see the error above); nothing was installed."

	found=$(php -r '
		$zip = new ZipArchive();
		if (true !== $zip->open($argv[1], ZipArchive::RDONLY) || 0 === $zip->numFiles) {
			exit(1);
		}
		$tops = [];
		for ($i = 0; $i < $zip->numFiles; $i++) {
			$tops[strtok($zip->getNameIndex($i), "/")] = true;
		}
		$version = "";
		for ($i = 0; 1 === count($tops) && $i < $zip->numFiles; $i++) {
			if (!preg_match("#^[^/]+/[^/]+\.php$#", $zip->getNameIndex($i))) {
				continue;
			}
			$head = $zip->getFromIndex($i, 8192);
			if (preg_match("/^[ \t\/*#@]*Plugin Name:/mi", $head) && preg_match("/^[ \t\/*#@]*Version:(.*)$/mi", $head, $match)) {
				$version = trim(preg_replace("/\s*(?:\*\/|\?>).*/", "", $match[1]));
				break;
			}
		}
		echo implode(",", array_keys($tops)), PHP_EOL, $version, PHP_EOL;
	' "$archive") \
		|| fail "the download from $package is not a usable zip archive; nothing was installed."
	found_slug=$(printf '%s\n' "$found" | sed -n 1p)
	found_version=$(printf '%s\n' "$found" | sed -n 2p)
	[ "$found_slug" = "$slug" ] \
		|| fail "the package from $package contains '$found_slug', expected '$slug'; nothing was installed."
	[ "$found_version" = "$version" ] \
		|| fail "the package from $package is version '$found_version', expected '$version'; nothing was installed."

	wp_bare plugin install "$archive" "$@"

	installed=$(wp_bare plugin get "$slug" --field=version) \
		|| fail 'the installed version could not be read (see the error above); it was not activated.'
	[ "$installed" = "$version" ] \
		|| fail "version '$installed' is installed, expected '$version'; it was not activated."
}

inventory=$(wp_bare plugin list --fields=name,version,status --format=csv) || {
	echo 'Managed plugins: the installed plugins could not be inspected (see the error above); nothing was changed.' >&2
	exit 1
}

# The list is read from fd 3 so that WP-CLI cannot consume it from stdin.
while read -r slug version package <&3; do
	[ -n "$slug" ] || continue
	row=$(printf '%s\n' "$inventory" | awk -F, -v slug="$slug" '$1 == slug')
	current=$(printf '%s\n' "$row" | cut -d, -f2)
	status=$(printf '%s\n' "$row" | cut -d, -f3)

	if [ -z "$row" ]; then
		install_package
		status=inactive
	elif [ "$mode" = update ] && [ -n "$current" ] \
		&& php -r 'exit(version_compare($argv[1], $argv[2], "<") ? 0 : 1);' "$current" "$version"; then
		install_package --force
	fi

	case $status in
	active | active-network) ;;
	*) wp_bare plugin activate "$slug" ;;
	esac
done 3<<EOF
$managed_plugins
EOF
