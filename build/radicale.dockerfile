ARG BASE=alpine
FROM ${BASE}

RUN apk add --no-cache radicale py3-bcrypt uwsgi uwsgi-python3

COPY radicale-config/config /etc/radicale/config
COPY radicale-config/uwsgi /etc/radicale/uwsgi
COPY --chmod=755 start.sh /start.sh

EXPOSE 5232
ENV START_ARGS="RADICALE_USER RADICALE_PASSWORD"
ENV START_CMD="uwsgi --ini /etc/radicale/uwsgi"
ENV START_HOOK='mkdir -p /run/radicale && printf "%s:%s\n" "$RADICALE_USER" "$RADICALE_PASSWORD" >/run/radicale/htpasswd'
CMD ["/start.sh"]
