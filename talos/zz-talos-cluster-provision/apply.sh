#!/usr/bin/env bash

set -eo pipefail

BASE_DIRECTORY=$(dirname "$0")
GET_PATCHES_SCRIPT="$BASE_DIRECTORY/config/get_patches.sh"

if [ ! -f "$GET_PATCHES_SCRIPT" ]; then
    echo "Couldn't find get_patches script at $GET_PATCHES_SCRIPT"
    exit 1
fi

if [[ ! -x "$GET_PATCHES_SCRIPT" ]]; then
    echo "get_patches script isn't marked as executable."
    exit 1
fi

MAPPING_FILE="$PWD/patchmapping.yaml"

if [ ! -f "$MAPPING_FILE" ]; then
    echo "Mapping file not found at $MAPPING_FILE."
    exit 1
fi

NODE_INPUT=$1
if [ -z "$NODE_INPUT" ]; then
    echo "Usage: $0 {node name} [additional args...]"
    exit 1
fi

apply_node() {
    local NODE_NAME=$1
    local NODE_CONFIG=$(yq ".nodes.$NODE_NAME" "$MAPPING_FILE")

    # NODE_IP overrides the yaml ip
    local IP=${NODE_IP:-$(echo "${NODE_CONFIG}" | yq ".ip" )}

    local TYPE=$(echo "${NODE_CONFIG}" | yq ".type" )
    local MACHINE_CONFIG="$BASE_DIRECTORY/config/machines/$(echo "${NODE_CONFIG}" | yq ".machineconfig" )"

    if [ ! -f "$MACHINE_CONFIG" ]; then
        echo "Machine config for $NODE_NAME not found at $MACHINE_CONFIG."
        exit 1
    fi

    local BASE_CONFIG_FILE=$(yq ".baseConfigs.${TYPE}" "$MAPPING_FILE")

    if [ ! -f "$BASE_CONFIG_FILE" ]; then
        echo "Couldn't find base config for type $TYPE at $BASE_CONFIG_FILE."
        exit 1
    fi

    local ADDITIONAL_ARGS="${@:2}"

    echo "Applying config to $TYPE node $NODE_NAME with ip $IP with machine config $MACHINE_CONFIG"
    if [ -n "$ADDITIONAL_ARGS" ]; then
        echo "with additional argument(s): $ADDITIONAL_ARGS"
    fi

    talosctl apply-config --file "$BASE_CONFIG_FILE" $($GET_PATCHES_SCRIPT "$TYPE") --config-patch "$MACHINE_CONFIG" --nodes "$IP" $ADDITIONAL_ARGS
}

GROUP_NODES=$(yq ".groups.$NODE_INPUT" "$MAPPING_FILE")

if [ "$GROUP_NODES" != "null" ] && [ -n "$GROUP_NODES" ]; then
    if [ -n "$NODE_IP" ]; then
        echo "NODE_IP can't be used with a group."
        exit 1
    fi

    echo "Applying config to all nodes in group $NODE_INPUT"
    echo -e "\e[31mWARNING: IF A NODE REBOOTS DURING THIS, YOU NEED TO CANCEL THE SUBSEQUENT APPLIES AS THIS SCRIPT DOES NOT WAIT FOR LONGHORN REBUILDS\e[0m"
    for NODE_IN_GROUP in $(yq ".groups.$NODE_INPUT[]" "$MAPPING_FILE"); do
        apply_node "$NODE_IN_GROUP" "${@:2}"
    done
    exit 0
fi

apply_node "$@"
