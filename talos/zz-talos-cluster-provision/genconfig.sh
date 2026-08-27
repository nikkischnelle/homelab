#!/usr/bin/env bash

set -eo pipefail

# renovate depName=ghcr.io/siderolabs/talos
TALOS_VERSION=v1.13.9

CLUSTER_NAME=homelab
CONTROL_PLANE_IP=10.20.20.150

IMAGECONFIG="imageconfig.yaml"
OUTPUT_DIR="/Volumes/config/temp/talosgen"

mkdir -p $OUTPUT_DIR

SECRETS_LOCATION="$OUTPUT_DIR/secrets.yaml"
OUTPUT_LOCATION="$OUTPUT_DIR/controlplane.yaml"

echo "Decrypting secrets"
rm $SECRETS_LOCATION 2> /dev/null || true
sops decrypt --output $SECRETS_LOCATION talsecret.sops.yaml

CONFIG=$(yq ".config" $IMAGECONFIG)
echo "Getting talos factory image id"
SCHEMATIC_ID=$(curl --fail -s -X POST --data "$CONFIG" @imageconfig.yaml https://factory.talos.dev/schematics | jq -re '.id' )
echo "Got schematic id $SCHEMATIC_ID"

while true; do
    read -p "Continue? [y/n]" yn
    case $yn in
        [Yy]* ) break;;
        [Nn]* ) exit 1;;
        * ) echo "Please answer yes or no.";;
    esac
done


if [[ $(yq -r ".secureboot" $IMAGECONFIG) == "true" ]]; then
    echo "Using secureboot image"
    IMAGE_PREFIX=factory.talos.dev/metal-installer-secureboot
else
    echo "NOT using secureboot image"
    IMAGE_PREFIX=factory.talos.dev/metal-installer
fi

echo "Generating config into $OUTPUT_LOCATION"
talosctl gen config --with-secrets $SECRETS_LOCATION $CLUSTER_NAME https://$CONTROL_PLANE_IP:6443 -o $OUTPUT_LOCATION -t controlplane --install-image $IMAGE_PREFIX/$SCHEMATIC_ID:$TALOS_VERSION

