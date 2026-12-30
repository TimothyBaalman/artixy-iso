#!/bin/bash
# Build the Artixy live ISO with artools on an Artix host.
#
# Usage: ./build.sh [extra buildiso options]
#   ./build.sh        full build
#   ./build.sh -q     show the settings buildiso would use, build nothing
#   HOME_SERVER_DIR=~/home-server ./build.sh
#                     also puts that folder on the ISO for desktop=homeserver.
#                     Passwords (.env and mosquitto/auth) and the robot
#                     simulator with its floor plan (robots) are left out. It
#                     still names your rooms, so keep that ISO to yourself.
#
# Needs: artools-iso (sudo pacman -S artools-iso). buildiso re-runs itself
# with sudo. The ISO lands in ~/artools-workspace/iso/artixy/.

set -euo pipefail

repo=$(cd "$(dirname "$0")" && pwd)
profile=artixy
init=runit

command -v buildiso >/dev/null || {
    echo "buildiso not found: install artools-iso (sudo pacman -S artools-iso)" >&2
    exit 1
}

# buildiso reads profiles from $WORKSPACE_DIR/iso-profiles when that exists
# (artools lib/iso/profile.sh). Point it at this repo.
workspace=${WORKSPACE_DIR:-$HOME/artools-workspace}
link=$workspace/iso-profiles
mkdir -p "$workspace"
if [[ -L $link ]]; then
    ln -sfn "$repo/iso-profiles" "$link"
elif [[ -e $link ]]; then
    echo "$link exists and is not a symlink; move it aside so it can point at $repo/iso-profiles" >&2
    exit 1
else
    ln -s "$repo/iso-profiles" "$link"
fi

# The home-server folder is never committed (see .gitignore). Always start
# clean, so an ISO built without HOME_SERVER_DIR does not carry an old copy.
payload=$repo/iso-profiles/$profile/live-overlay/usr/share/artixy/home-server
rm -rf "$payload"
if [[ -n ${HOME_SERVER_DIR:-} ]]; then
    [[ -f $HOME_SERVER_DIR/docker-compose.yml && -f $HOME_SERVER_DIR/setup.sh ]] || {
        echo "HOME_SERVER_DIR=$HOME_SERVER_DIR has no docker-compose.yml and setup.sh" >&2
        exit 1
    }
    mkdir -p "$payload"
    tar -C "$HOME_SERVER_DIR" --exclude=./.env --exclude=./mosquitto/auth --exclude=./.git --exclude=./robots \
        --exclude='./homeassistant/.storage' --exclude='*.db' --exclude='*.db-*' --exclude='*.log*' \
        --exclude='secrets.yaml' -cf - . | tar -C "$payload" --no-same-owner -xf -
fi

exec buildiso -p "$profile" -i "$init" "$@"
