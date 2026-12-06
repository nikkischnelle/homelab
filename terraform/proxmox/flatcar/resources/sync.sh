#!/bin/bash

CONTAINER_ENGINE="${CONTAINER_ENGINE:-docker}"

REPO_URL="${REPO_URL}"
# VMs provisioned before the move to codeberg still pass the github ssh url
if [[ "$REPO_URL" == "git@github.com:nikkischnelle/homelab.git" ]]; then
    REPO_URL="https://codeberg.org/nikkischnelle/homelab.git"
fi
SUB_DIR="${SUB_DIR}"
REPO_PATH="podman"
REPO_DIR="/opt/repo"
SOPS_FILES="*.sops.*"

LOCAL_SOPS_SECRETS_DIR=/sops

SCRIPT_LOCATION_REPO="terraform/proxmox/flatcar/resources/sync.sh"
SCRIPT_LOCATION_LOCAL="/sync/sync.sh"
LAST_SYNC_FILE="/sync/last-sync"
METRICS_FILE="/sync/metrics/gitops_sync.prom"
SYNC_SUCCEEDED=false

REPO_PATH=${REPO_PATH:-"."}

write_metrics() {
    local now last_success=""
    now=$(date +%s)
    mkdir -p "$(dirname "$METRICS_FILE")"
    if [[ "$SYNC_SUCCEEDED" == true ]]; then
        last_success=$now
    elif [[ -f "$METRICS_FILE" ]]; then
        last_success=$(awk '/^gitops_sync_last_success_timestamp_seconds /{print $2}' "$METRICS_FILE")
    fi
    {
        echo "# TYPE gitops_sync_last_run_timestamp_seconds gauge"
        echo "gitops_sync_last_run_timestamp_seconds $now"
        echo "# TYPE gitops_sync_last_run_success gauge"
        echo "gitops_sync_last_run_success $([[ "$SYNC_SUCCEEDED" == true ]] && echo 1 || echo 0)"
        if [[ -n "$last_success" ]]; then
            echo "# TYPE gitops_sync_last_success_timestamp_seconds gauge"
            echo "gitops_sync_last_success_timestamp_seconds $last_success"
        fi
    } > "$METRICS_FILE.tmp" && mv "$METRICS_FILE.tmp" "$METRICS_FILE"
}
trap write_metrics EXIT

mark_synced() {
    SYNC_SUCCEEDED=true
    printf 'timestamp=%s\ncommit=%s\nimage=%s\n' \
        "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
        "$(git -C "$REPO_DIR" rev-parse HEAD)" \
        "${SYNC_IMAGE:-unknown}" > "$LAST_SYNC_FILE.tmp" && mv "$LAST_SYNC_FILE.tmp" "$LAST_SYNC_FILE"
}

if [[ ! -f "/secrets/age.txt" ]]; then
    echo "Secrets not yet provisioned by Terraform. Skipping run."
    exit 0
fi

export SOPS_AGE_KEY_FILE="/secrets/age.txt"

if [ ! -d "$REPO_DIR/.git" ]; then
    echo "Directory empty. Cloning repository..."
    git clone "$REPO_URL" "$REPO_DIR" || exit 1
fi

cd $REPO_DIR || exit 1
git remote set-url origin "$REPO_URL"
git fetch || exit 1
git reset origin/main --hard || exit 1

cp "$SCRIPT_LOCATION_REPO" "$SCRIPT_LOCATION_LOCAL.tmp" && chmod 755 "$SCRIPT_LOCATION_LOCAL.tmp" && mv "$SCRIPT_LOCATION_LOCAL.tmp" "$SCRIPT_LOCATION_LOCAL"

echo "Syncing $SUB_DIR..."
cd "$REPO_DIR/$REPO_PATH/$SUB_DIR" || { echo "$SUB_DIR not found in repository. exiting."; exit 1; }

if [[ ! -f "compose.yaml" ]]; then
    echo "No compose.yaml found for $SUB_DIR. Exiting..."
    exit 1
fi

SECRETS_CHANGED=false
BEFORE_SECRETS=$(pwd)
cd secrets

for i in $( find . -type f -name "$SOPS_FILES" ); do
    if [[ -f "$i" ]]; then
        OLD_SUM=""
        if [[ -f "$LOCAL_SOPS_SECRETS_DIR/$i.sha256" ]]; then
            OLD_SUM=$(cat "$LOCAL_SOPS_SECRETS_DIR/$i.sha256")
        fi

        NEW_SUM=$(sha256sum "$i" | awk '{print $1}')

        if [[ "$OLD_SUM" != "$NEW_SUM" ]]; then
            echo "Secrets changed for $service: $i. Decrypting..."
            base=$(basename $i)
            new_file_name="${base/.sops/}"
            tmp_file=$(mktemp)

            if ! sops --decrypt "$i" > "$tmp_file"; then
                echo "Failed to decrypt $i for $service. Keeping the old version..."
                rm -f "$tmp_file"
                continue
            fi

            rmdir "$LOCAL_SOPS_SECRETS_DIR/$new_file_name" 2>/dev/null || true
            cat "$tmp_file" > "$LOCAL_SOPS_SECRETS_DIR/$new_file_name"
            rm -f "$tmp_file"
            SECRETS_CHANGED=true
            echo "Decrypted $i for $service."

            echo $NEW_SUM > $LOCAL_SOPS_SECRETS_DIR/$i.sha256
        fi
    fi
done

cd $BEFORE_SECRETS

OLD_SUM=""

if [[ -f "compose.yaml.sha256" ]]; then
    OLD_SUM=$(cat compose.yaml.sha256)
fi

NEW_SUM=$(cat compose.yaml $(find "$REPO_DIR/$REPO_PATH/shared" -type f 2>/dev/null | sort) | sha256sum | awk '{print $1}')

COMPOSE_CHANGED=false
if [[ "$OLD_SUM" != "$NEW_SUM" ]]; then
    COMPOSE_CHANGED=true
    echo "Compose file changed for $service."
fi

if [[ "$SECRETS_CHANGED" = false && "$COMPOSE_CHANGED" = false ]]; then
    echo "No changes detected for $service. Skipping full restart. Ensuring all containers are up"
    $CONTAINER_ENGINE compose up -d || exit 1
    mark_synced
    exit 0
fi

$CONTAINER_ENGINE compose pull && $CONTAINER_ENGINE compose down
$CONTAINER_ENGINE compose up -d || exit 1

echo $NEW_SUM > compose.yaml.sha256
mark_synced
