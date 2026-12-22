ARG BASE=python:slim
FROM ${BASE}

# Empty installs the latest release
ARG ANKI_VERSION=""

RUN pip install --root-user-action ignore "anki${ANKI_VERSION:+==$ANKI_VERSION}"
COPY --chmod=755 start.sh /start.sh

HEALTHCHECK \
	--interval=30s \
	--timeout=10s \
	--start-period=5s \
	--retries=3 \
	CMD python -c 'from urllib.request import urlopen; urlopen("http://127.0.0.1:8080/health")'

EXPOSE 8080
ENV PASSWORDS_HASHED=1
VOLUME ["/root/.syncserver"]
ENV START_ARGS="ANKI_USER ANKI_PASSWORD"
ENV START_CMD="python -m anki.syncserver"
ENV START_HOOK='export SYNC_USER1="${ANKI_USER}:${ANKI_PASSWORD}"'
# https://aleksac.me/blog/dont-use-pythondontwritebytecode-in-your-dockerfiles/
ENV PYTHONDONTWRITEBYTECODE=1

ENTRYPOINT ["/start.sh"]
