#!/bin/sh
set -eu

version=${1:?WordPress image version is required}

if ! wp core is-installed --skip-plugins --skip-themes; then
	echo 'WordPress is not installed. Run make setup first.' >&2
	exit 1
fi

installed=$(wp core version)
if php -r 'exit(version_compare($argv[1], $argv[2], "<") ? 0 : 1);' "$installed" "$version"; then
	wp core update --version="$version" --skip-plugins --skip-themes
fi

wp core update-db --skip-plugins --skip-themes
sh /scripts/plugins.sh update
