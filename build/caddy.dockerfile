ARG BUILDER=caddy:builder-alpine
ARG BASE=caddy:latest

FROM ${BUILDER} AS builder

ARG CLOUDFLARE_VERSION=latest
ARG FORWARDPROXY_REF=naive

RUN /usr/bin/xcaddy build \
	--with github.com/caddy-dns/cloudflare@${CLOUDFLARE_VERSION} \
	--with github.com/caddyserver/forwardproxy=github.com/klzgrad/forwardproxy@${FORWARDPROXY_REF}

FROM ${BASE}

COPY --from=builder /usr/bin/caddy /usr/bin/caddy
COPY --chmod=755 start.sh /start.sh

WORKDIR /
ENV START_ARGS="CADDY_CF_API_TOKEN CADDY_USER CADDY_TUN_PASS CADDY_PROXY_PASS DOMAIN"
ENV START_CMD="caddy run --config /Caddyfile --adapter caddyfile"
CMD ["/start.sh"]
