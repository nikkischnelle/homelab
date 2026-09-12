#!/bin/bash

TYPE=$1

if [ -z "$TYPE" ]; then
	echo "Usage: $0 {type}"
	exit 1
fi

BASE_DIR=$(dirname $0)

if [ ! -d "$BASE_DIR" ]; then
	echo "Couldn't find the directory this script is in somehow"
	exit 1
fi

ALL_DIR="$BASE_DIR/general/all"
TYPE_DIR="$BASE_DIR/general/$TYPE"

if [ ! -d "$ALL_DIR" ]; then
	echo "Couldn't find the directory with patches for all machines at $ALL_DIR."
	exit 1
fi
if [ ! -d "$TYPE_DIR" ]; then
	echo "Couldn't find the directory with patches for type $TYPE at $TYPE_DIR."
	exit 1
fi

function collect() {
	DIR=$1
	OUTPUT=""
	for f in "$DIR"/*; do
		OUTPUT="$OUTPUT --config-patch $f"
	done
	echo $OUTPUT
}

echo "$(collect "$TYPE_DIR") $(collect "$ALL_DIR")"
