#!/bin/sh
set -eu

tag="docker.mrcubee.net/velocity:latest"
java="${JAVA_MAJOR:-21}"

printf '==> Build %s (Java %s)\n' "$tag" "$java"
docker build \
  --build-arg JAVA_MAJOR="$java" \
  -t "$tag" .

printf '==> Push %s\n' "$tag"
docker push "$tag"
