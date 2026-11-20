#!/bin/bash

CONTAINER_ENGINE="${CONTAINER_ENGINE:-docker}"

REPO_URL="${REPO_URL}"
SUB_DIR="${SUB_DIR}"
REPO_PATH="podman"
REPO_DIR="/opt/repo"
SOPS_FILES="*.sops.*"

LOCAL_SOPS_SECRETS_DIR=/sops

SCRIPT_LOCATION_REPO="terraform/proxmox/flatcar/resources/sync.sh"
SCRIPT_LOCATION_LOCAL="/sync/sync.sh"

REPO_PATH=${REPO_PATH:-"."}

if [[ ! -f "/secrets/age.txt" ]] || [[ ! -f "/secrets/deploy_key" ]]; then
    echo "Secrets not yet provisioned by Terraform. Skipping run."
    exit 0
fi

KNOWN_HOSTS="/sync/known_hosts"

if [[ -f "$KNOWN_HOSTS" ]]; then
    export GIT_SSH_COMMAND="ssh -i /secrets/deploy_key -o StrictHostKeyChecking=yes -o UserKnownHostsFile=$KNOWN_HOSTS"
else
    # VMs provisioned before known_hosts was added to ignition; this script updates itself from the repo
    echo "No $KNOWN_HOSTS found. Falling back to trust on first use."
    export GIT_SSH_COMMAND="ssh -i /secrets/deploy_key -o StrictHostKeyChecking=accept-new"
fi
export SOPS_AGE_KEY_FILE="/secrets/age.txt"

if [ ! -d "$REPO_DIR/.git" ]; then
    echo "Directory empty. Cloning repository..."
    git clone "$REPO_URL" "$REPO_DIR"
fi

cd $REPO_DIR || exit 1
git fetch
git reset origin/main --hard

cp $SCRIPT_LOCATION_REPO $SCRIPT_LOCATION_LOCAL

echo "Syncing $SUB_DIR..."
cd "$REPO_DIR/$REPO_PATH/$SUB_DIR" || (echo "$SUB_DIR not found in repository. exiting." && exit 1)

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
            SECRETS_CHANGED=true
            echo "Secrets changed for $service: $i. Decrypting..."
            base=$(basename $i)
            new_file_name="${base/.sops/}"
            rmdir $LOCAL_SOPS_SECRETS_DIR/$new_file_name || true

            sops --decrypt $i > $LOCAL_SOPS_SECRETS_DIR/$new_file_name

            if [ $? -ne 0 ]; then
                echo "Failed to decrypt $i for $service. Skipping..."
                continue
            else
                echo "Decrypted $i for $service."
            fi

            echo $NEW_SUM > $LOCAL_SOPS_SECRETS_DIR/$i.sha256
        fi
    fi
done

cd $BEFORE_SECRETS

OLD_SUM=""

if [[ -f "compose.yaml.sha256" ]]; then
    OLD_SUM=$(cat compose.yaml.sha256)
fi

NEW_SUM=$(sha256sum compose.yaml | awk '{print $1}')

COMPOSE_CHANGED=false
if [[ "$OLD_SUM" != "$NEW_SUM" ]]; then
    COMPOSE_CHANGED=true
    echo "Compose file changed for $service."
fi

if [[ "$SECRETS_CHANGED" = false && "$COMPOSE_CHANGED" = false ]]; then
    echo "No changes detected for $service. Skipping full restart. Ensuring all containers are up"
    $CONTAINER_ENGINE compose up -d
    exit 0
fi

$CONTAINER_ENGINE compose pull && $CONTAINER_ENGINE compose down
$CONTAINER_ENGINE compose up -d

echo $NEW_SUM > compose.yaml.sha256
