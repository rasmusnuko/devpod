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

# ── Add your packages here ────────────────────────────────────────────────────
# RUN apt-get update && apt-get install -y \
#     your-package-here \
#     && rm -rf /var/lib/apt/lists/*

# ─────────────────────────────────────────────────────────────────────────────

RUN mkdir -p /var/run/sshd

COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

EXPOSE 22

ENTRYPOINT ["/entrypoint.sh"]
