# opencode-selfhost

[![GitHub](https://img.shields.io/badge/GitHub-Repo-181717?style=flat-square&logo=github)](https://github.com/danifernandezs/opencode-selfhost) [![License: CC BY-SA 4.0](https://img.shields.io/badge/License-CC_BY--SA_4.0-blue?style=flat-square)](https://creativecommons.org/licenses/by-sa/4.0/)

Self-hosted [OpenCode](https://opencode.ai) v2 server running in Docker behind a Caddy reverse proxy with automatic HTTPS. Connect from any machine via TUI (`opencode --server`). Only the API endpoints under `/api/*` are exposed, the web UI and all other endpoints are blocked.

## How it works

```
[Your laptop / workstation]
        │
        │  opencode --server https://oc.yourdomain.com
        ▼
┌─────────────────────────────────────────┐
│  Caddy :443 (TLS auto, Let's Encrypt)   │
│    ↓ /api/* only (web UI blocked)       │
│  opencode serve :4096 (localhost only)  │
│    ↓                                    │
│  opencode.db + projects/ (volumes)      │
└─────────────────────────────────────────┘
              [VPS]
```

The server holds your sessions, projects, and tools. You connect to it remotely, your local machine doesn't need the code or dependencies installed.

## Prerequisites

- A VPS with Docker and Docker Compose
- A domain name pointing to the VPS (A record)
- An LLM endpoint (e.g. LiteLLM proxy) with API key

## Quick start

1. **Clone the repo**

   ```bash
   git clone https://github.com/danifernandezs/opencode-selfhost.git
   cd opencode-selfhost
   ```

2. **Copy and edit the environment file**

   ```bash
   cp .env.example .env
   # Edit .env: set DOMAIN and OPENCODE_PASSWORD
   # Generate a password: openssl rand -base64 32
   ```

3. **Copy and edit the LLM config**

   ```bash
   cp opencode.json.example opencode.json
   # Edit opencode.json: set your provider, API key, and models
   ```

4. **Point your domain to the VPS** (A record to your VPS IP)

5. **Start the services**

   ```bash
   docker compose up -d
   ```

## Usage

OpenCode v2 clients send their **working directory** to the server as the session location. That path must exist on *both* machines: the client validates it locally (never reading code from it), while the server works on the real code in its `/projects` volume.

1. **Create a matching empty directory locally, once:**

   ```bash
   sudo mkdir -p /projects && sudo chown "$USER" /projects
   mkdir -p /projects/my-project
   ```

2. **Connect:**

   ```bash
   OPENCODE_PASSWORD=your-server-password \
     opencode --server https://oc.yourdomain.com /projects/my-project
   ```

Already inside the TUI? Switch projects with the `/cd` slash command (e.g. `/cd /projects/other-project`) — it moves the session to a server-side directory.

> The password is passed to the client through `OPENCODE_PASSWORD` and sent as
> Basic auth (username `opencode`). Other HTTP clients work the same way:
> `curl -u opencode:your-server-password https://oc.yourdomain.com/api/info`.
> The web UI is blocked by Caddy: only `/api/*` endpoints are proxied.

## Configuration

### Environment (`.env`)

| Variable | Description |
|----------|-------------|
| `DOMAIN` | Domain name for Caddy TLS (e.g. `oc.yourdomain.com`) |
| `OPENCODE_PASSWORD` | Server password (Basic auth, username `opencode`) |

### LLM provider (`opencode.json`)

See [`opencode.json.example`](opencode.json.example) for the template. Configure your OpenAI-compatible endpoint, API key, and model definitions (cost, context limits, output limits).

## Upgrading

### From V1 (before OpenCode 2.x)

1. **Back up your data** before touching anything:

   ```bash
   docker run --rm -v opencode-selfhost_opencode-data:/data -v "$PWD:/backup" alpine \
     tar czf /backup/opencode-data-backup.tar.gz -C /data .
   ```

2. **Rename the password variable** in your `.env`:
   `OPENCODE_SERVER_PASSWORD` → `OPENCODE_PASSWORD` (V2 ignores the old name
   and would generate a random password on every start).

3. Pull and restart:

   ```bash
   git pull && docker compose pull && docker compose up -d
   ```

4. Update your clients: OpenCode v2 uses `opencode --server <url>` instead of
   the old `opencode attach`. Old v1 clients cannot connect to a v2 server.

> OpenCode v2 reads the same data directory (`/root/.local/share/opencode`) and
> ships a built-in V1 migration for old sessions.

### To a newer OpenCode version

The base image is pinned. To move to a new release, change `OPENCODE_VERSION`
in the `Dockerfile` to the desired tag (see
[releases](https://github.com/anomalyco/opencode/releases)), then build and
push — Watchtower picks the new image up on your VPS automatically.

## Data persistence

| Volume | Contains | Survives rebuild? |
|--------|----------|-------------------|
| `opencode-data` | Sessions, DB, snapshots | Yes |
| `opencode-cache` | Downloaded tools (ripgrep, LSPs) | Yes (re-downloadable) |
| `caddy-data` | TLS certificates | Yes |
| `./projects` (bind mount) | Your code repos | Yes |

> **Never** run `docker compose down -v` — the `-v` flag destroys volumes and all session history.

## License

This project is licensed under [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/) — see [`LICENSE.txt`](LICENSE.txt) for details.
