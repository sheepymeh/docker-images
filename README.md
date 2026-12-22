# docker-images

Docker images for a small set of self-hosted services and PostgreSQL with [pgsty VectorChord](https://github.com/pgsty/vchord) and an interface compatible with [tensorchord/vchord-postgres pg18-v1.1.1](https://hub.docker.com/layers/tensorchord/vchord-postgres/pg18-v1.1.1/images/sha256-2cfaf4ea4cf744dd53c750b82901fb1bc118a4e3b96ab5b499ce690b4f124cd8).

The GitHub Actions workflows publish multi-architecture images (`linux/amd64` and `linux/arm64`) to GitHub Container Registry (GHCR).

## Images

| Image | GHCR image | Purpose |
| --- | --- | --- |
| Anki Sync Server | `ghcr.io/sheepymeh/docker-images/anki` | Anki's built-in sync server |
| Caddy | `ghcr.io/sheepymeh/docker-images/caddy` | Caddy with the Cloudflare DNS module and the `naive` forwardproxy fork |
| Radicale | `ghcr.io/sheepymeh/docker-images/radicale` | CalDAV and CardDAV server behind uWSGI |
| PostgreSQL + VectorChord | `ghcr.io/sheepymeh/docker-images/postgres` | PostgreSQL with VectorChord and pgvector installed |

Anki, Caddy, and Radicale publish the `latest` tag. PostgreSQL publishes tags of the form `pg<major>-latest` and `pg<major>-v<version>`; for example, `pg17-latest` and `pg17-v<version>`. The PostgreSQL workflow currently builds majors 15 through 19.

## Run an image

### Anki Sync Server

```sh
docker run -d --name anki-sync \
  -p 8080:8080 \
  -v anki-data:/root/.syncserver \
  -e ANKI_USER='your-user' \
  -e ANKI_PASSWORD='paste-PHC-format-password-hash-here' \
  ghcr.io/sheepymeh/docker-images/anki:latest
```

The container exposes port `8080` and has a health check at `/health`. It stores sync data in Anki's default `/root/.syncserver` directory; the named volume keeps it across container replacement. Because the image enables `PASSWORDS_HASHED=1`, `ANKI_PASSWORD` must be a PHC-format hash, not the plain password. Anki's [sync server manual](https://docs.ankiweb.net/manual/sync-server#hashed-passwords) links to a tool for generating one.

### Caddy

This image does not include a Caddyfile. Mount your own configuration at `/Caddyfile`; the container runs it with the Caddyfile adapter.

```sh
docker run -d --name caddy \
  -v "$PWD/Caddyfile:/Caddyfile:ro" \
  -e CADDY_CF_API_TOKEN='your-cloudflare-token' \
  -e CADDY_USER='your-user' \
  -e CADDY_TUN_PASS='your-tunnel-password' \
  -e CADDY_PROXY_PASS='your-proxy-password' \
  -e DOMAIN='example.com' \
  ghcr.io/sheepymeh/docker-images/caddy:latest
```

Publish the ports required by your Caddyfile with `-p` options. The image's startup script requires all five variables shown above.

### Radicale

```sh
docker run -d --name radicale \
  -p 5232:5232 \
  -v radicale-data:/var/lib/radicale/collections \
  -e RADICALE_USER='your-user' \
  -e RADICALE_PASSWORD='paste-bcrypt-hash-here' \
  ghcr.io/sheepymeh/docker-images/radicale:latest
```

The image listens on port `5232`. Its included configuration enables bcrypt htpasswd authentication and warning-level logging. Generate a hash with `htpasswd -nB your-user` and set `RADICALE_PASSWORD` to the value after the colon. The named volume keeps calendar and address-book data across container replacement.

### PostgreSQL with VectorChord

```sh
docker run -d --name vchord-postgres \
  -p 5432:5432 \
  -e POSTGRES_PASSWORD='change-this-password' \
  -v postgres-data:/var/lib/postgresql/data \
  ghcr.io/sheepymeh/docker-images/postgres:pg17-latest
```

The image installs VectorChord and pgvector and starts PostgreSQL with VectorChord preloaded. Enable the extensions in each database where you need them:

```sql
CREATE EXTENSION IF NOT EXISTS vector;
CREATE EXTENSION IF NOT EXISTS vchord CASCADE;
```

Use the matching PostgreSQL major tag for your deployment, such as `pg16-latest` or `pg18-latest`.

## Build locally

Run these commands from the repository root. The Docker build context is `build/` because the Dockerfiles copy files from that directory.

```sh
docker build -f build/anki.dockerfile -t local/anki-sync:latest build/
docker build -f build/caddy.dockerfile -t local/caddy:latest build/
docker build -f build/radicale.dockerfile -t local/radicale:latest build/
```

Build PostgreSQL by choosing a PostgreSQL major and a VectorChord release available from [pgsty/vchord releases](https://github.com/pgsty/vchord/releases):

```sh
docker build -f build/postgres.dockerfile \
  --build-arg PG_MAJOR=17 \
  --build-arg VCHORD_VERSION=<version> \
  -t local/vchord-postgres:17 build/
```

The `scripts/inputs.sh` helper resolves upstream versions and image digests used by the image build workflows. It accepts `anki`, `caddy`, `radicale`, or `postgres` as its argument.

## Runtime environment variables

The Anki, Caddy, and Radicale images use `build/start.sh`, which requires the variables listed here. For these variables, you can provide a `NAME_FILE` variable instead; the startup script reads its value from that file when `NAME` is unset or empty.

| Image | Required variables |
| --- | --- |
| Anki | `ANKI_USER`, `ANKI_PASSWORD` (PHC-format hash) |
| Caddy | `CADDY_CF_API_TOKEN`, `CADDY_USER`, `CADDY_TUN_PASS`, `CADDY_PROXY_PASS`, `DOMAIN` |
| Radicale | `RADICALE_USER`, `RADICALE_PASSWORD` (bcrypt hash) |

The PostgreSQL image uses the standard PostgreSQL container variables, including `POSTGRES_PASSWORD` for initial setup. Dispatch the PostgreSQL workflow with **force** enabled to rebuild all supported majors after a PostgreSQL base image or pgvector package update.
