#!/bin/bash
set -e

USERS_FILE="/run/config/users.json"

if [ ! -f "$USERS_FILE" ]; then
    echo "ERROR: users.json not found at $USERS_FILE"
    echo "Mount your users.json: - ./users.json:/run/config/users.json:ro"
    exit 1
fi

# Resolve dotfiles source: clone remote repo or fall back to local mount
if [ -n "${DOTFILES_REPO:-}" ]; then
    echo "Cloning dotfiles from $DOTFILES_REPO ..."
    git clone --depth=1 "$DOTFILES_REPO" /tmp/dotfiles-clone
    export DOTFILES_DIR=/tmp/dotfiles-clone
else
    export DOTFILES_DIR=/run/dotfiles
fi

python3 - <<'PYEOF'
import json, subprocess, os, glob, shutil

with open("/run/config/users.json") as f:
    config = json.load(f)

for role, user in config["users"].items():
    username = user["username"]
    password = user["password"]
    shell    = user.get("shell", "/bin/bash")

    if subprocess.run(["id", username], capture_output=True).returncode != 0:
        subprocess.run(["useradd", "-m", "-s", shell, username], check=True)
    else:
        subprocess.run(["usermod", "-s", shell, username], check=True)

    subprocess.run(["bash", "-c", f"echo '{username}:{password}' | chpasswd"], check=True)

    if user.get("sudo", role == "admin"):
        subprocess.run(["usermod", "-aG", "sudo", username], check=True)
        with open(f"/etc/sudoers.d/{username}", "w") as f:
            f.write(f"{username} ALL=(ALL) NOPASSWD:ALL\n")
        os.chmod(f"/etc/sudoers.d/{username}", 0o440)

    for group in user.get("groups", []):
        subprocess.run(["groupadd", "-f", group], check=True)
        subprocess.run(["usermod", "-aG", group, username], check=True)

    ssh_key = user.get("ssh_public_key", "").strip()
    if ssh_key:
        ssh_dir = f"/home/{username}/.ssh"
        os.makedirs(ssh_dir, exist_ok=True)
        with open(f"{ssh_dir}/authorized_keys", "w") as f:
            f.write(ssh_key + "\n")
        subprocess.run(["chown", "-R", f"{username}:{username}", ssh_dir], check=True)
        os.chmod(ssh_dir, 0o700)
        os.chmod(f"{ssh_dir}/authorized_keys", 0o600)

    api_key = user.get("anthropic_api_key", "").strip()
    key_file = f"/home/{username}/.anthropic_key"
    if api_key:
        with open(key_file, "w") as f:
            f.write(f'export ANTHROPIC_API_KEY="{api_key}"\n')
        subprocess.run(["chown", f"{username}:{username}", key_file], check=True)
        os.chmod(key_file, 0o600)
    elif os.path.exists(key_file):
        os.remove(key_file)

    print(f"  [{role}] user '{username}' configured")

# Seed dotfiles into every user's home (only copies files that don't exist yet,
# so re-creating the container won't overwrite changes made inside).
dotfiles_src = os.environ.get("DOTFILES_DIR", "/run/dotfiles")
if os.path.isdir(dotfiles_src):
    all_dotfiles = glob.glob(f"{dotfiles_src}/.*") + glob.glob(f"{dotfiles_src}/*")
    for _role, _user in config["users"].items():
        _uname = _user["username"]
        for src in all_dotfiles:
            fname = os.path.basename(src)
            if not fname or fname in (".", ".."):
                continue
            dst = f"/home/{_uname}/{fname}"
            if not os.path.exists(dst):
                shutil.copy2(src, dst)
                subprocess.run(["chown", f"{_uname}:{_uname}", dst], check=True)
    print("  dotfiles seeded into user homes")

PYEOF

# Configure SSH
sed -i 's/#PermitRootLogin.*/PermitRootLogin no/' /etc/ssh/sshd_config
sed -i 's/#PasswordAuthentication.*/PasswordAuthentication yes/' /etc/ssh/sshd_config
sed -i 's/#PubkeyAuthentication.*/PubkeyAuthentication yes/' /etc/ssh/sshd_config

service ssh start
echo "SSH server started on port 22"

exec sleep infinity
