#!/usr/bin/env bash

set -eo pipefail

BASE_DIRECTORY=$(dirname $0)
GET_PATCHES_SCRIPT=$BASE_DIRECTORY/config/get_patches.sh

if [ ! -f "$GET_PATCHES_SCRIPT" ]; then
    echo "Couldn't find get_patches script at $GET_PATCHES_SCRIPT"
    exit 1
fi
if [[ ! -x "$GET_PATCHES_SCRIPT" ]]; then
    echo "get_patches script isn't marked as executable."
    exit 1
fi

MAPPING_FILE=$PWD/patchmapping.yaml

if [ ! -f "$MAPPING_FILE" ]; then
    echo "Mapping file not found at $MAPPING_FILE."
    exit 1
fi

NODE=$1
if [ -z "$NODE" ]; then
    echo "Usage: $0 {node name}"
    exit 1
fi

NODE_CONFIG=$(yq ".nodes.$NODE" $MAPPING_FILE)

IP=$(echo "${NODE_CONFIG}" | yq ".ip" )
TYPE=$(echo "${NODE_CONFIG}" | yq ".type" )
MACHINE_CONFIG="$BASE_DIRECTORY/config/machines/$(echo "${NODE_CONFIG}" | yq ".machineconfig" )"

if [ ! -f "$MACHINE_CONFIG" ]; then
    echo "Machine config not found at $MACHINE_CONFIG."
    exit 1
fi

BASE_CONFIG_FILE=$(yq ".baseConfigs.${TYPE}" $MAPPING_FILE)

if [ ! -f "$BASE_CONFIG_FILE" ]; then
    echo "Couldn't find base config for type $TYPE at $BASE_CONFIG_FILE."
    exit 1
fi

ADDITIONAL_ARGS=${@:2}

echo "Applying config to $TYPE node $NODE with ip $IP with machine config $MACHINE_CONFIG"
if [ ! -z "$ADDITIONAL_ARGS" ]; then
    echo "with additional argument(s): $ADDITIONAL_ARGS"
fi

talosctl apply-config --file "$BASE_CONFIG_FILE" $($GET_PATCHES_SCRIPT $TYPE) --config-patch $MACHINE_CONFIG --nodes $IP $ADDITIONAL_ARGS
