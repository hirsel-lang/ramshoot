#!/usr/bin/env bash
# A host build can pass even when the image lacks the executable's loader.
set -euo pipefail
cd -- "${1:?expected the prepared site directory}"
image=$(docker build --quiet .)
container=$(docker run --detach --publish 127.0.0.1::8080 "$image")
cleanup() {
    if (( $? != 0 )); then docker logs --tail 40 "$container" >&2 || true; fi
    docker rm --force "$container" >/dev/null
}
trap cleanup EXIT

origin="http://$(docker port "$container" 8080/tcp)"
for path in '' install.sh; do
    curl --fail --silent --show-error --retry 4 --retry-connrefused --retry-max-time 15 \
        --max-time 5 "$origin/$path" | cmp - "srv/${path:-index.html}"
done
