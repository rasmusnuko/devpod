FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive

# ── Base packages ─────────────────────────────────────────────────────────────
RUN apt-get update && apt-get install -y \
    sudo \
    openssh-server \
    python3 \
    curl \
    wget \
    git \
    vim \
    nano \
    build-essential \
    ca-certificates \
    locales \
    tzdata \
    && locale-gen en_US.UTF-8 \
    && rm -rf /var/lib/apt/lists/*

ENV LANG=en_US.UTF-8
ENV LANGUAGE=en_US:en
ENV LC_ALL=en_US.UTF-8

# ── Zsh + Oh My Zsh + tmux ───────────────────────────────────────────────────
RUN apt-get update && apt-get install -y zsh tmux \
    && rm -rf /var/lib/apt/lists/* \
    && git clone --depth=1 https://github.com/ohmyzsh/ohmyzsh.git /opt/oh-my-zsh \
    && git clone --depth=1 https://github.com/zsh-users/zsh-autosuggestions \
           /opt/oh-my-zsh/custom/plugins/zsh-autosuggestions \
    && git clone --depth=1 https://github.com/zsh-users/zsh-syntax-highlighting \
           /opt/oh-my-zsh/custom/plugins/zsh-syntax-highlighting \
    && chmod -R 755 /opt/oh-my-zsh

# ── Claude Code ───────────────────────────────────────────────────────────────
RUN apt-get update && apt-get install -y nodejs npm \
    && npm install -g @anthropic-ai/claude-code \
    && rm -rf /var/lib/apt/lists/*

# ── .NET development ──────────────────────────────────────────────────────────
RUN apt-get update && apt-get install -y \
    dotnet-sdk-8.0 \
    && rm -rf /var/lib/apt/lists/*

ENV DOTNET_CLI_TELEMETRY_OPTOUT=1 \
    DOTNET_NOLOGO=1

# ── Add your packages here ────────────────────────────────────────────────────
# RUN apt-get update && apt-get install -y \
#     your-package-here \
#     && rm -rf /var/lib/apt/lists/*

# ── Docker-in-Docker (socket passthrough) ────────────────────────────────────
# Uncomment to run Docker commands inside the container.
# Also uncomment the docker.sock volume in docker-compose.yml.
# RUN apt-get update && apt-get install -y \
#     docker.io \
#     && rm -rf /var/lib/apt/lists/*

# ─────────────────────────────────────────────────────────────────────────────

RUN mkdir -p /var/run/sshd

COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

EXPOSE 22

ENTRYPOINT ["/entrypoint.sh"]
