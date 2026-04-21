.PHONY: up down build shell logs restart

up:
	docker compose up -d

down:
	docker compose down

build:
	docker compose build --no-cache

restart:
	docker compose restart

logs:
	docker compose logs -f

# Open a root shell in the running container
shell:
	docker compose exec ubuntu-dev bash

# SSH into the container as the dev user (reads SSH_PORT from .env or defaults to 2222)
ssh-dev:
	ssh -p $${SSH_PORT:-2222} $$(python3 -c "import json; print(json.load(open('secrets.json'))['users']['dev']['username'])") localhost
