# Check available versions at: https://github.com/anomalyco/opencode/releases
ARG OPENCODE_VERSION=2.5.1
FROM ghcr.io/anomalyco/opencode:${OPENCODE_VERSION}

# Runs as root intentionally: the agent needs to install packages,
# clone repos, and manage files inside the container at runtime.
RUN apk add --no-cache \
    git \
    jq \
    curl
