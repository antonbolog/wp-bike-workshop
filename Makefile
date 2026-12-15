.PHONY: up setup update stop

up:
	docker compose up -d --wait

setup: up
	docker compose run --rm cli sh /scripts/setup.sh

update: up
	version=$$(docker compose exec -T wordpress php -r 'require "/usr/src/wordpress/wp-includes/version.php"; echo $$wp_version;') && \
		docker compose run --rm cli sh /scripts/update.sh "$$version"

stop:
	docker compose stop
