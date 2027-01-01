#!/usr/bin/env bash
# A host build can pass even when the image lacks the executable's loader.
set -euo pipefail
tests=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
cd -- "${1:?expected the prepared site directory}"
image=$(docker build --quiet .)
container=$(docker run --detach --publish 127.0.0.1::8080 "$image")
cleanup() {
    if (( $? != 0 )); then docker logs --tail 40 "$container" >&2 || true; fi
    docker rm --force "$container" >/dev/null
    if [[ -n ${response:-} ]]; then rm -f -- "$response"; fi
}
trap cleanup EXIT

origin="http://$(docker port "$container" 8080/tcp)"
response=$(mktemp)
for path in '' site.js install.sh; do
    # Docker's proxy may reset a connection before the server starts listening.
    # Retrying into a file lets curl discard any partial response.
    curl --fail --silent --show-error --retry 4 --retry-all-errors --retry-max-time 15 \
        --max-time 5 --output "$response" "$origin/$path"
    cmp "$response" "srv/${path:-index.html}"
done
node "$tests/test-yard.cjs" "$origin/"
