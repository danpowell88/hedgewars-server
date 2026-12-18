# hedgewars-server

A small Docker image for a [Hedgewars](https://www.hedgewars.org/) dedicated lobby server. Players connect to it from the game's *Network game → Specify address* screen and create or join rooms there.

- The server binary comes from Debian trixie's `hedgewars` package (1.0.2, matching the current Windows/macOS/Linux clients). The client is only installed in the build stage, so the runtime image is just `debian:trixie-slim` plus three libraries and `netbase` (for /etc/protocols).
- Runs as an unprivileged user (UID 10001). It needs no volumes and no capabilities.
- GitHub Actions builds `ghcr.io/danpowell88/hedgewars-server:latest` on every push and weekly, to pick up base image updates.

## Run

```sh
docker run -d --name hedgewars -p 46631:46631/tcp \
  --read-only --cap-drop=ALL --security-opt=no-new-privileges:true \
  ghcr.io/danpowell88/hedgewars-server:latest
```

| Variable | Default | Purpose |
|---|---|---|
| `PORT` | `46631` | TCP port the lobby listens on |

There are no accounts: without the official server's database, any nickname is accepted.

## Watchdog

`hedgewars-server` resolves every client address. If that lookup fails (for example a brief DNS outage), the exception can stop its accept loop while the port stays open, so clients connect but never get a greeting. The entrypoint checks for the greeting on localhost every `WATCHDOG_INTERVAL` seconds (default 300) and exits after `WATCHDOG_FAILS` failed checks in a row (default 2), so Docker's restart policy brings the server back.
