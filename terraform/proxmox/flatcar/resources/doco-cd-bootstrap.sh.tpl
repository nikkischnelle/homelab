#!/bin/sh
set -eu

if [ -n "$(docker ps -aq --filter label=com.docker.compose.project=doco-cd)" ]; then
    exit 0
fi

docker volume create doco-cd_data >/dev/null

exec docker run --rm \
    -v /var/run/docker.sock:/var/run/docker.sock \
    -v /etc/secrets/age.txt:/run/secrets/sops_age_key:ro \
    -v doco-cd_data:/data \
    -e SELF_UPDATE_ENABLED=true \
    -e SOPS_AGE_KEY_FILE=/run/secrets/sops_age_key \
    -e DEPLOY_CONFIG_BASE_DIR="docker/${directory}" \
    -e POLL_CONFIG="- url: ${repo_url}
  reference: main" \
    "${bootstrap_image}" apply-self --bootstrap
