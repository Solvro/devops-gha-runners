# actions runner images

list of images:

- `base-debian`: the base image - just the runner on debian:stable and nothing else
- `base-arch`: same as `base-debian` but for arch
- `node`: `base-debian` + a bunch of node versions installed via nvm, using 26 by default, with pnpm preinstalled
- `website-deploy`: `node` + awscli, ssh, sshpass, rsync
- `arch-pkgbuild`: `base-arch` + rust, base-devel, yq & aws-cli-v2; makepkg set to use all available cpu threads
