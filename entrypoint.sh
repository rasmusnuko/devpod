#!/bin/bash
set -e

SECRETS_FILE="/run/config/secrets.json"

if [ ! -f "$SECRETS_FILE" ]; then
    echo "ERROR: secrets.json not found at $SECRETS_FILE"
    echo "Mount your secrets.json: - ./secrets.json:/run/config/secrets.json:ro"
    exit 1
fi

python3 - <<'PYEOF'
import json, subprocess, os, sys

secrets_path = "/run/config/secrets.json"

with open(secrets_path) as f:
    secrets = json.load(f)

for role, user in secrets["users"].items():
    username = user["username"]
    password = user["password"]

    result = subprocess.run(["id", username], capture_output=True)
    if result.returncode != 0:
        subprocess.run(["useradd", "-m", "-s", "/bin/bash", username], check=True)

    subprocess.run(["bash", "-c", f"echo '{username}:{password}' | chpasswd"], check=True)

    if role == "admin":
        subprocess.run(["usermod", "-aG", "sudo", username], check=True)
        sudoers_line = f"{username} ALL=(ALL) NOPASSWD:ALL\n"
        with open(f"/etc/sudoers.d/{username}", "w") as f:
            f.write(sudoers_line)
        os.chmod(f"/etc/sudoers.d/{username}", 0o440)

    ssh_key = user.get("ssh_public_key", "").strip()
    if ssh_key:
        ssh_dir = f"/home/{username}/.ssh"
        os.makedirs(ssh_dir, exist_ok=True)
        with open(f"{ssh_dir}/authorized_keys", "w") as f:
            f.write(ssh_key + "\n")
        subprocess.run(["chown", "-R", f"{username}:{username}", ssh_dir], check=True)
        os.chmod(ssh_dir, 0o700)
        os.chmod(f"{ssh_dir}/authorized_keys", 0o600)

    print(f"  [{role}] user '{username}' configured")

# Seed dotfiles into every user's home (only copies files that don't exist yet,
# so re-creating the container won't overwrite changes made inside).
import glob as _glob, shutil as _shutil
dotfiles_src = "/run/dotfiles"
if os.path.isdir(dotfiles_src):
    all_dotfiles = _glob.glob(f"{dotfiles_src}/.*") + _glob.glob(f"{dotfiles_src}/*")
    for _role, _user in secrets["users"].items():
        _uname = _user["username"]
        for src in all_dotfiles:
            fname = os.path.basename(src)
            if not fname or fname in (".", ".."):
                continue
            dst = f"/home/{_uname}/{fname}"
            if not os.path.exists(dst):
                _shutil.copy2(src, dst)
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
