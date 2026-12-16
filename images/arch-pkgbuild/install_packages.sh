#!/bin/bash
set -xeuo pipefail

# packages
pacman -Syu --noconfirm base-devel cargo yq aws-cli-v2

# enable multithreaded compilation
echo 'MAKEFLAGS="-j`nproc`"' >> /etc/makepkg.conf
