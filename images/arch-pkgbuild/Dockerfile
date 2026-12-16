ARG IMAGE_NAME=ghcr.io/solvro/devops-gha-runners
FROM $IMAGE_NAME:base-arch

RUN \
  --mount=type=bind,dst=/ctx \
  --mount=type=tmpfs,dst=/tmp \
  --mount=type=cache,id=arch-cache,dst=/var/cache \
  --mount=type=cache,id=arch-pacman,dst=/var/lib/pacman/sync \
  sudo /ctx/install_packages.sh
