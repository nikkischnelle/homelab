#!/usr/bin/env bash

# Compares the kata config shipped with a node's kata-containers extension to my copy in kata.yaml.

set -eo pipefail

BASE_DIRECTORY=$(dirname "$0")
KATA_PATCH="$BASE_DIRECTORY/config/general/all/kata.yaml"
EXTENSION_CONFIG="/usr/local/share/kata-containers/configuration.toml"

MAPPING_FILE="$PWD/patchmapping.yaml"

if [ ! -f "$MAPPING_FILE" ]; then
    echo "Mapping file not found at $MAPPING_FILE."
    exit 1
fi

NODE_NAME=$1
if [ -z "$NODE_NAME" ]; then
    echo "Usage: $0 {node name}"
    exit 1
fi

IP=$(yq ".nodes.$NODE_NAME.ip" "$MAPPING_FILE")
if [ "$IP" == "null" ]; then
    echo "Node $NODE_NAME not found in $MAPPING_FILE."
    exit 1
fi

strip_comments() {
    grep -v -E '^\s*(#|$)'
}

OUR_CONFIG=$(yq 'select(.kind == "EtcFileConfig" and .name == "kata-configuration.toml") | .contents' "$KATA_PATCH")
CHANGED_KEYS=$(echo "$OUR_CONFIG" | grep "# changed$" | cut -d= -f1 | xargs | tr ' ' '|')

drop_changed() {
    if [ -n "$CHANGED_KEYS" ]; then
        grep -v -E "^\s*($CHANGED_KEYS)\s*="
    else
        cat
    fi
}

if diff <(talosctl -n "$IP" read "$EXTENSION_CONFIG" | strip_comments | drop_changed) \
        <(echo "$OUR_CONFIG" | strip_comments | drop_changed); then
    echo "Kata config on $NODE_NAME matches copy (ignoring: ${CHANGED_KEYS//|/, })."
else
    echo "Kata config on $NODE_NAME differs from copy (< extension, > mine). Update $KATA_PATCH."
    exit 1
fi
