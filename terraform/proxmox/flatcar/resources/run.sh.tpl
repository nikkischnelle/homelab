#!/bin/bash

HELPER_IMAGE="${image}"

if timeout 120 docker pull -q "$HELPER_IMAGE" || docker image inspect "$HELPER_IMAGE" >/dev/null 2>&1; then
    IMAGE="$HELPER_IMAGE"
    CMD=(bash /sync/sync.sh)
else
    echo "Helper image $HELPER_IMAGE unavailable. Falling back to alpine."
    IMAGE="alpine:latest"
    CMD=(/bin/sh -c "apk add --no-cache bash git sops docker-cli docker-cli-compose && bash /sync/sync.sh")
fi

exec docker run --rm \
    -v /var/run/docker.sock:/var/run/docker.sock \
    -v /opt/repo:/opt/repo \
    -v /opt/bin/sync:/sync \
    -v /sops:/sops \
    -v /etc/secrets:/secrets:ro \
    -e CONTAINER_ENGINE="docker" \
    -e REPO_URL="${repo_url}" \
    -e SUB_DIR="${directory}" \
    -e SYNC_IMAGE="$IMAGE" \
    "$IMAGE" "$${CMD[@]}"
