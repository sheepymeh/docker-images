ARG PG_MAJOR=19
FROM postgres:${PG_MAJOR}

ARG PG_MAJOR
ARG VCHORD_VERSION=1.5.0

RUN set -eux; \
    arch="$(dpkg --print-architecture)"; \
    apt-get update; \
    apt-get install -y --no-install-recommends ca-certificates curl "postgresql-${PG_MAJOR}-pgvector"; \
    deb="postgresql-${PG_MAJOR}-vchord_${VCHORD_VERSION}-1_${arch}.deb"; \
    base="https://github.com/pgsty/vchord/releases/download/${VCHORD_VERSION}"; \
    cd /tmp; \
    curl -fsSLO "${base}/${deb}"; \
    curl -fsSLO "${base}/${deb}.sha256"; \
    sha256sum -c "${deb}.sha256"; \
    apt-get install -y --no-install-recommends "./${deb}"; \
    rm -f "/tmp/${deb}" "/tmp/${deb}.sha256"; \
    apt-get purge -y --auto-remove curl; \
    rm -rf /var/lib/apt/lists/*

CMD ["postgres", "-c", "shared_preload_libraries=vchord.so"]
