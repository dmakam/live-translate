# Deployment

There are two ways to run Live Translate. Both use Docker.

| Option | Use when | Files |
|---|---|---|
| **A. A server of its own** | New team, new server, nothing else on ports 80/443 | `docker-compose.standalone.yml`, `caddy/Caddyfile.standalone` |
| **B. Behind an existing shared Caddy** | The original VPS, where several apps share one Caddy container | `docker-compose.yml`, `caddy/translate.caddy`, `deploy.sh` |

Everything (event links, keys) lives in two places: the `.env` file and the Docker volume
`live-translate-data`. Back those up and you can rebuild anywhere.

---

## A. A server of its own (recommended for a new team)

### 1. Server

Any Linux VPS with Docker and the Docker Compose plugin. Sizing is in
[CAPACITY-AND-COSTS.md](CAPACITY-AND-COSTS.md); 1 core / 2 GB is fine to start.

```bash
# Ubuntu / Debian: install Docker if it is not there
curl -fsSL https://get.docker.com | sh
```

Open ports 80 and 443 (TCP) and 443 (UDP) in the firewall.

### 2. Domain

Create a DNS **A record**, e.g. `translate.example.org` -> the server's IP. Wait until
`ping translate.example.org` shows the right IP. HTTPS is mandatory: browsers only allow screen
capture and audio on secure pages.

### 3. Code and settings

```bash
git clone https://github.com/dmakam/live-translate.git
cd live-translate
cp .env.example .env
nano .env        # set DOMAIN and the keys; see CONFIGURATION.md
```

Enter API keys without leaving them in your shell history, for example:

```bash
read -s -p "Anthropic key: " K; echo; sed -i "s|^ANTHROPIC_API_KEY=.*|ANTHROPIC_API_KEY=$K|" .env; unset K
```

### 4. Start

```bash
docker compose -f docker-compose.standalone.yml up -d --build
docker compose -f docker-compose.standalone.yml logs -f live-translate   # Ctrl+C to stop watching
```

Caddy fetches the HTTPS certificate on its own in about a minute. Open `https://<DOMAIN>/`.

### 5. Check

```bash
curl -s https://<DOMAIN>/api/config
# {"claude":true,...,"stt":"elevenlabs","video":true}   <- true/false shows which keys are working
```

### Update to a new version

```bash
cd live-translate && git pull && docker compose -f docker-compose.standalone.yml up -d --build
```

Open listener pages reload themselves within a few seconds when the web files changed (see
ARCHITECTURE.md, "Automatic update"). Reload the organiser page yourself. **Do not update during a
live event**: the restart interrupts everything for 10-20 seconds.

---

## B. Behind an existing shared Caddy (the original VPS)

The original server runs several apps behind one Caddy container (`signal-desk-app-caddy-1`) whose
Caddyfile ends with `import /etc/caddy/sites/*.caddy`; `/home/deploy/caddy-sites` is mounted there.

```bash
cd ~/live-translate && git pull && bash deploy.sh
```

`deploy.sh`:
1. lists running containers and stops if the shared Caddy is not running,
2. finds Caddy's Docker network and joins the app to it,
3. creates `.env` from `.env.example` on the first run,
4. builds and starts `live-translate` and `live-translate-tts`,
5. copies `caddy/translate.caddy` to `/home/deploy/caddy-sites/`, validates and reloads Caddy,
6. prints a health check and the free-voice speed test.

It never edits the shared Caddyfile. To use another domain, change the first line of
`caddy/translate.caddy`.

Applying changed keys only (no code change):

```bash
docker compose up -d --force-recreate live-translate
```

---

## Operations

| Task | Command |
|---|---|
| Live logs | `docker logs -f live-translate` |
| Voice / recognition errors | `docker logs live-translate --since 30m 2>&1 \| grep -i "elevenlabs\|voice:\|scribe\|video:"` |
| Resource use | `docker stats --no-stream live-translate live-translate-tts` |
| Restart | `docker restart live-translate` |
| Which build is live | `docker logs live-translate 2>&1 \| grep "Web build"` |
| Check a key is loaded (first 3 characters only) | `docker exec live-translate printenv ELEVENLABS_API_KEY \| cut -c1-3` |

### Backups

```bash
# event links
docker run --rm -v live-translate_live-translate-data:/d -v "$PWD":/b alpine tar czf /b/rooms-backup.tgz -C /d .
# settings (contains secrets: store safely)
cp .env ~/live-translate-env.backup
```

The volume name is `<folder>_live-translate-data`; check with `docker volume ls`.

### Moving to a new server

1. Set up the new server with option A or B and copy `.env` across (for option A add `DOMAIN`).
2. Restore event links: `docker run --rm -v live-translate_live-translate-data:/d -v "$PWD":/b alpine tar xzf /b/rooms-backup.tgz -C /d`
3. Start it, test with a temporary DNS name or the server IP in `/etc/hosts`.
4. Change the DNS A record to the new IP. Listener pages reconnect by themselves.

### Bigger server, same IP

Most VPS providers (including Bluehost self-managed VPS) can resize CPU/RAM in place from their
control panel. The IP, Docker volumes and `.env` stay. Afterwards raise the app's memory cap:
add `APP_MEM_LIMIT=1500m` to `.env` and run the update command.

---
Live Translate is designed and built by [Satyasai Dhiraj Makam](https://www.linkedin.com/in/dhirajmakam/). MIT License.
