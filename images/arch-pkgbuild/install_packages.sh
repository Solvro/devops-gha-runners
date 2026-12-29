#!/bin/bash
set -xeuo pipefail

# packages
pacman -Syu --noconfirm base-devel cargo yq aws-cli-v2

# enable multithreaded compilation
echo 'MAKEFLAGS="-j`nproc`"' >> /etc/makepkg.conf.d/i_paid_for_the_whole_cpu.conf
