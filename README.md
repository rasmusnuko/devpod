# devpod

A Docker template that spins up a persistent Ubuntu 24.04 development container with SSH access, Claude Code, configurable users, and dotfile seeding.

## Quick start

```bash
# 1. Copy and fill in user credentials
cp users_template.json users.json
$EDITOR users.json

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
| `users_template.json` | Copy to `users.json` and fill in credentials |
| `.env.template` | Copy to `.env` to set SSH port, container name, timezone |
| `dotfiles/` | Files seeded into every user's home on first run |
| `ssh_config.snippet` | Static SSH config example |
| `Makefile` | Convenience commands |

## Configuring users

Copy `users_template.json` to `users.json` (gitignored) and fill it in. All fields except `username` and `password` are optional.

```json
{
  "users": {
    "admin": {
      "username": "ada",
      "password": "hunter2",
      "sudo": true,
      "shell": "/bin/bash",
      "groups": ["docker"],
      "ssh_public_key": "ssh-ed25519 AAAA...",
      "anthropic_api_key": "sk-ant-..."
    },
    "dev": {
      "username": "bob",
      "password": "hunter2",
      "sudo": false,
      "shell": "/bin/bash",
      "groups": [],
      "ssh_public_key": "",
      "anthropic_api_key": ""
    }
  }
}
```

| Field | Default | Description |
|-------|---------|-------------|
| `username` | — | Linux username |
| `password` | — | Login password |
| `sudo` | `true` for role `admin`, else `false` | Passwordless sudo |
| `shell` | `/bin/bash` | Login shell |
| `groups` | `[]` | Extra Linux groups (e.g. `["docker"]`) |
| `ssh_public_key` | `""` | Public key for passwordless SSH |
| `anthropic_api_key` | `""` | Sets `ANTHROPIC_API_KEY` in the user's shell — required for Claude Code |

Add as many users as needed by adding more keys to the `"users"` object.

## Claude Code

Claude Code is installed in the image. To use it, add your Anthropic API key to `users.json`:

```json
"anthropic_api_key": "sk-ant-..."
```

The key is written to `~/.anthropic_key` on startup and sourced automatically in `.bashrc`. Once set, SSH in and run:

```bash
claude
```

Get an API key at [console.anthropic.com](https://console.anthropic.com).

## Adding packages

Edit the `Dockerfile` and add to the marked block:

```dockerfile
RUN apt-get update && apt-get install -y \
    python3-pip \
    ripgrep \
    && rm -rf /var/lib/apt/lists/*
```

Then rebuild: `make build && make up`

## Adding repos

Mount your local repos in `docker-compose.yml`:

```yaml
volumes:
  - /home/you/projects/myapp:/home/bob/myapp
```

## Dotfiles

Files in `dotfiles/` are copied into every user's home directory the first time the container starts. Existing files are never overwritten, so edits made inside the container persist across restarts.

Edit `dotfiles/.bashrc`, `dotfiles/.vimrc`, and `dotfiles/.gitconfig` before the first `make up`.

## SSH config (host machine)

Run `make ssh-config` to print a ready-to-paste `~/.ssh/config` block pre-filled from your `.env` and `users.json`. After appending it you can connect with:

```bash
ssh ubuntu-dev
```

## Docker-in-Docker

To run Docker commands inside the container:

1. Uncomment the `docker.io` block in `Dockerfile`
2. Uncomment the `/var/run/docker.sock` line in `docker-compose.yml`
3. Add `"docker"` to the user's `groups` in `users.json`
4. `make build && make up`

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
