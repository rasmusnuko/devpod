.PHONY: up down build shell logs restart ssh-config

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

# Print a ready-to-paste ~/.ssh/config block based on your .env and secrets.json
ssh-config:
	@PORT=$$(grep '^SSH_PORT' .env 2>/dev/null | cut -d= -f2 | tr -d '[:space:]' || echo 2222); \
	NAME=$$(grep '^CONTAINER_NAME' .env 2>/dev/null | cut -d= -f2 | tr -d '[:space:]' || echo ubuntu-dev); \
	DEV=$$(python3 -c "import json; print(json.load(open('secrets.json'))['users']['dev']['username'])" 2>/dev/null || echo dev); \
	echo "# Append to ~/.ssh/config:"; \
	echo ""; \
	echo "Host $$NAME"; \
	echo "    HostName           localhost"; \
	echo "    Port               $$PORT"; \
	echo "    User               $$DEV"; \
	echo "    StrictHostKeyChecking no"; \
	echo "    UserKnownHostsFile /dev/null"
