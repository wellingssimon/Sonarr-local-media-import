#!/usr/bin/env bash
set -euo pipefail

repo_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
source_branch=local/no-media-probe
upstream_branch=upstream/v5-develop
image_tag=${SONARR_LOCAL_IMAGE:-local/sonarr:v5-develop-local-no-media-probe}
base_image=${SONARR_BASE_IMAGE:-lscr.io/linuxserver/sonarr:develop}
compose_dir=${MEDIA_CONSUMERS_DIR:-/mnt/apps/Docker/MediaConsumers}

if [[ $(git -C "$repo_root" branch --show-current) != "$source_branch" ]]; then
    printf 'Switch to %s before building.\n' "$source_branch" >&2
    exit 1
fi

if ! git -C "$repo_root" diff --quiet || ! git -C "$repo_root" diff --cached --quiet; then
    printf 'Commit or stash tracked changes before updating the local Sonarr branch.\n' >&2
    exit 1
fi

if [[ ${1:-} != '--no-update' ]]; then
    git -C "$repo_root" fetch upstream v5-develop
    git -C "$repo_root" rebase "$upstream_branch"
fi

docker run --rm \
    -e HOME=/tmp \
    -v "$repo_root:/src" \
    -w /src \
    node:22-bookworm \
    bash -lc 'corepack enable && corepack prepare yarn@1.22.22 --activate && yarn install --frozen-lockfile && yarn build --env production'

docker run --rm \
    -e HOME=/tmp \
    -v "$repo_root:/src" \
    -w /src \
    mcr.microsoft.com/dotnet/sdk:10.0-alpine \
    dotnet msbuild -restore src/Sonarr.sln \
        -p:SelfContained=true \
        -p:Configuration=Release \
        -p:AssemblyConfiguration=develop \
        -p:Platform=Posix \
        -p:RuntimeIdentifiers=linux-musl-x64 \
        -p:EnableWindowsTargeting=true \
        -t:PublishAllRids

docker build \
    --build-arg "BASE_IMAGE=$base_image" \
    -t "$image_tag" \
    -f "$repo_root/docker/Dockerfile.local-media-import" \
    "$repo_root"

MEDIA_CONSUMERS_DIR="$compose_dir" SONARR_LOCAL_IMAGE="$image_tag" \
    docker compose -f "$compose_dir/docker-compose.yml" up -d sonarr
