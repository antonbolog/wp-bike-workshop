.PHONY: up setup stop

up:
	docker compose up -d --wait

setup: up
	docker compose run --rm cli sh /scripts/setup.sh

stop:
	docker compose stop
