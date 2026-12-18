#!/bin/bash
# Run hedgewars-server under a small watchdog.
# The server resolves every client's address (getNameInfo); if that lookup fails (e.g. a DNS blip), the exception
# can kill its accept loop while the listening socket stays open: connections hang with no greeting forever.
# The watchdog checks for the greeting on localhost and exits after repeated failures so Docker restarts the container.
set -u
/usr/local/bin/hedgewars-server --port="$PORT" --dedicated=True &
pid=$!
trap 'kill -TERM "$pid" 2>/dev/null; wait "$pid"; exit 0' TERM INT
probe() {
  timeout 10 bash -c 'exec 3<>/dev/tcp/127.0.0.1/'"$PORT"' && head -c 9 <&3' 2>/dev/null | grep -q CONNECTED
}
fails=0
while kill -0 "$pid" 2>/dev/null; do
  sleep "${WATCHDOG_INTERVAL:-300}" & wait $!
  # one retry: the server rate-limits reconnects per IP (about 3 per 30 s), so keep probes sparse
  if probe || { sleep 10; probe; }; then
    fails=0
  else
    fails=$((fails + 1))
    echo "watchdog: no greeting from the server (${fails}/${WATCHDOG_FAILS:-2})"
  fi
  if [ "$fails" -ge "${WATCHDOG_FAILS:-2}" ]; then
    echo "watchdog: server stopped accepting connections; exiting so Docker restarts it"
    kill -TERM "$pid" 2>/dev/null; sleep 5; kill -KILL "$pid" 2>/dev/null
    exit 1
  fi
done
wait "$pid"
