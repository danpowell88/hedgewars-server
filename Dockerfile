# Hedgewars dedicated lobby server (hedgewars-server from Debian's hedgewars package).
# The full client package is only installed in the build stage; the runtime image carries just the
# server binary and the three libraries it links against.
FROM debian:trixie-slim AS build
RUN apt-get update && \
    DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends hedgewars && \
    cp /usr/lib/hedgewars/bin/hedgewars-server /hedgewars-server

FROM debian:trixie-slim
LABEL org.opencontainers.image.title="Hedgewars dedicated server" \
      org.opencontainers.image.source="https://github.com/danpowell88/hedgewars-server"
RUN apt-get update && \
    apt-get install -y --no-install-recommends libgmp10 libffi8 libnuma1 netbase && \
    rm -rf /var/lib/apt/lists/* && \
    useradd -r -u 10001 -s /usr/sbin/nologin hedgewars
COPY --from=build /hedgewars-server /usr/local/bin/hedgewars-server
COPY entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod 755 /usr/local/bin/entrypoint.sh
ENV PORT=46631 \
    WATCHDOG_INTERVAL=300 \
    WATCHDOG_FAILS=2
USER hedgewars
EXPOSE 46631/tcp
ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
