#!/bin/bash
USER_NAME=nikki

CHOOSE_SHELL=/bin/bash
PACKAGES="wireguard-tools"

root() {
	apt update && apt full-upgrade -y
	apt install -y $PACKAGES
	if [ -d "/home/$USER_NAME" ]; then
		echo "User directory already exists. Exiting..."
		exit 1
	fi

	useradd -m $USER_NAME -s $CHOOSE_SHELL
}

if [ $(id -u) -e 0 ]; then
	echo "Running root updates & createuser"
	root
else
	echo "Re-run as root!"
	exit 1
fi

