# devpod

A Docker template that spins up a persistent Ubuntu 24.04 development container with SSH access, configurable users, and dotfile seeding.

## Quick start

```bash
# 1. Copy and fill in secrets
cp secrets_template.json secrets.json
$EDITOR secrets.json

# 2. (Optional) copy and adjust environment variables
cp .env.template .env
$EDITOR .env

# 3. Build and start
make up

# 4. SSH in
make ssh-dev
```

## File overview

| File | Purpose |
|------|---------|
| `Dockerfile` | Ubuntu 24.04 image — add packages here |
| `docker-compose.yml` | Service definition — add repo volumes here |
| `entrypoint.sh` | Creates users, seeds dotfiles, starts SSH |
| `secrets_template.json` | Copy to `secrets.json` and fill in credentials |
| `.env.template` | Copy to `.env` to set SSH port, container name, timezone |
| `dotfiles/` | Files seeded into every user's home on first run |
| `ssh_config.snippet` | Static SSH config example |
| `Makefile` | Convenience commands |

## Adding packages

Uncomment the block in `Dockerfile` and list your packages:

```dockerfile
RUN apt-get update && apt-get install -y \
    nodejs \
    python3-pip \
    && rm -rf /var/lib/apt/lists/*
```

Then rebuild: `make build && make up`

## Adding users

Add entries to `secrets.json`. The key name is the role — only `"admin"` gets passwordless sudo; every other key creates a regular user.

```json
{
  "users": {
    "admin": { "username": "admin", "password": "...", "ssh_public_key": "" },
    "dev":   { "username": "dev",   "password": "...", "ssh_public_key": "" },
    "alice": { "username": "alice", "password": "...", "ssh_public_key": "" }
  }
}
```

SSH public keys are optional — paste a key string to enable passwordless login.

## Adding repos

Mount your local repos in `docker-compose.yml`:

```yaml
volumes:
  - /home/you/projects/myapp:/home/dev/myapp
```

## Dotfiles

Files in `dotfiles/` are copied into every user's home directory the first time the container starts. Existing files are never overwritten, so edits made inside the container persist across restarts.

Edit `dotfiles/.bashrc`, `dotfiles/.vimrc`, and `dotfiles/.gitconfig` to taste before the first `make up`.

## SSH config (host machine)

Run `make ssh-config` to print a ready-to-paste `~/.ssh/config` block pre-filled from your `.env` and `secrets.json`. After appending it you can connect with:

```bash
ssh ubuntu-dev
```

## Docker-in-Docker

To run Docker commands inside the container:

1. Uncomment the `docker.io` block in `Dockerfile`
2. Uncomment the `/var/run/docker.sock` line in `docker-compose.yml`
3. `make build && make up`

The container shares the host Docker socket (no privileged mode required).

## Makefile reference

| Command | Action |
|---------|--------|
| `make up` | Start container in background |
| `make down` | Stop and remove container |
| `make build` | Rebuild image from scratch |
| `make restart` | Restart running container |
| `make logs` | Follow container logs |
| `make shell` | Open a root shell in the container |
| `make ssh-dev` | SSH in as the dev user |
| `make ssh-config` | Print SSH config block for your host |
