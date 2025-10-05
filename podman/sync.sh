#!/bin/bash

CONTAINER_ENGINE="docker"

REPO_DIR="$HOME/homelab"
SUB_DIR="podman"
SOPS_FILE="compose.env.sops"

USE_SUDO=false
USE_DOAS=true

if [ "$USE_DOAS" = true ]; then
    CONTAINER_ENGINE="doas $CONTAINER_ENGINE"
    USE_SUDO=false
fi

if [ "$USE_SUDO" = true ]; then
    CONTAINER_ENGINE="sudo $CONTAINER_ENGINE"
fi

cd $REPO_DIR
git fetch
git reset origin/main --hard

for service in $(ls $SUB_DIR); do
    # skip if file
    [ -f $REPO_DIR/$SUB_DIR/$service ] && continue

    echo "Syncing $service..."
    cd $REPO_DIR/$SUB_DIR/$service

    if [[ ! -f "compose.yaml" ]]; then
        echo "No compose.yaml found for $service. Skipping..."
        continue
    fi


    if [[ -f "$SOPS_FILE" ]]; then
        # check if secrets changed by sha256sum
        if [[ -f "$SOPS_FILE.sha256" ]]; then
            OLD_SUM=$(cat $SOPS_FILE.sha256)
        else
            OLD_SUM=""
        fi

        if [[ -f "$SOPS_FILE" ]]; then
            NEW_SUM=$(sha256sum $SOPS_FILE | awk '{print $1}')
        else
            NEW_SUM=""
        fi

        SECRETS_CHANGED=false

        # if not same, decrypt
        if [[ "$OLD_SUM" != "$NEW_SUM" ]]; then
            SECRETS_CHANGED=true
            echo "Secrets changed for $service. Decrypting..."
            sops --decrypt --input-type dotenv --output-type dotenv $SOPS_FILE > compose.env

            if [ $? -ne 0 ]; then
                echo "Failed to decrypt $SOPS_FILE for $service. Skipping..."
                continue
            else
                echo "Decrypted $SOPS_FILE for $service successfully."
            fi

            # save new sha256sum
            echo $NEW_SUM > $SOPS_FILE.sha256
        fi
    else
        echo "No $SOPS_FILE found for $service. Skipping decryption."
    fi

    # check if compose.yaml changed by sha256sum
    if [[ -f "compose.yaml.sha256" ]]; then
        OLD_SUM=$(cat compose.yaml.sha256)
    else
        OLD_SUM=""
    fi

    NEW_SUM=$(sha256sum compose.yaml | awk '{print $1}')

    COMPOSE_CHANGED=false
    if [[ "$OLD_SUM" != "$NEW_SUM" ]]; then
        COMPOSE_CHANGED=true
        echo "Compose file changed for $service."
        # save new sha256sum
        echo $NEW_SUM > compose.yaml.sha256
    fi

    if [[ "$SECRETS_CHANGED" = false && "$COMPOSE_CHANGED" = false ]]; then
        echo "No changes detected for $service. Skipping..."
        continue
    fi

    $CONTAINER_ENGINE compose pull
    $CONTAINER_ENGINE compose down
    $CONTAINER_ENGINE compose up -d
done
