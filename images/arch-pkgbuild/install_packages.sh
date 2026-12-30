#!/bin/bash
set -xeuo pipefail

# packages
pacman -Syu --noconfirm base-devel cargo yq aws-cli-v2 sccache

# enable multithreaded compilation
echo 'MAKEFLAGS="-j`nproc`"' >> /etc/makepkg.conf.d/i_paid_for_the_whole_cpu.conf

# enable sccache in makepkg when S3 credentials are provided
cat <<'EOF' > /etc/makepkg.conf.d/sccache.conf
if [[ -n "${SCCACHE_S3_ACCESS_KEY_ID:-}" && -n "${SCCACHE_S3_SECRET_ACCESS_KEY:-}" ]]; then
  export AWS_ACCESS_KEY_ID="$SCCACHE_S3_ACCESS_KEY_ID"
  export AWS_SECRET_ACCESS_KEY="$SCCACHE_S3_SECRET_ACCESS_KEY"
  export RUSTC_WRAPPER=/usr/bin/sccache
  export CARGO_INCREMENTAL=0
  export SCCACHE_BUCKET="${SCCACHE_BUCKET:-gha-sccache-arch}"
  export SCCACHE_ENDPOINT="${SCCACHE_ENDPOINT:-https://s3pwr.solvro.cloud}"
  export SCCACHE_REGION="${SCCACHE_REGION:-garage}"
  export SCCACHE_S3_KEY_PREFIX="${SCCACHE_S3_KEY_PREFIX:-arch}"
  export SCCACHE_IDLE_TIMEOUT=0
fi
EOF
