#!/bin/bash
set -euo pipefail

ENVIRONMENT="${1:-}"
TAG="${2:-latest}"

if [[ "$ENVIRONMENT" != "dev" && "$ENVIRONMENT" != "prod" ]]; then
    echo "Usage: ./build.sh <dev|prod> [tag]"
    exit 1
fi

CURRENT_BRANCH=$(git branch --show-current)

if [[ "$ENVIRONMENT" == "dev" && "$CURRENT_BRANCH" != "dev" ]]; then
    echo "ERROR: Development image must be built from dev branch."
    exit 1
fi

if [[ "$ENVIRONMENT" == "prod" && "$CURRENT_BRANCH" != "master" ]]; then
    echo "ERROR: Production image must be built from master branch."
    exit 1
fi

IMAGE="nilavarasan/${ENVIRONMENT}:${TAG}"

echo "Building image: ${IMAGE}"

docker build -t "$IMAGE" .

echo "Pushing image: ${IMAGE}"

docker push "$IMAGE"

echo "Successfully pushed ${IMAGE}"
