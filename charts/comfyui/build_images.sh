#!/bin/bash

PUSH_LATEST=false
COMFYUI_VERSION=master
TEMPLATE_VERSION=1

while [[ "$#" -gt 0 ]]; do
    case $1 in
        --latest) PUSH_LATEST=true ;;
        --version) COMFYUI_VERSION="$2" ;;
        --template-version) TEMPLATE_VERSION="$2" ;;
    esac
    shift
done

COMFYUI_VERSION=${COMFYUI_VERSION:-"master"}
IMAGE_TAG="${COMFYUI_VERSION}-${TEMPLATE_VERSION}"
CUDA_TAGS=(-t ghcr.io/kalavai-net/comfyui-cuda:$IMAGE_TAG)
ROCM_TAGS=(-t ghcr.io/kalavai-net/comfyui-rocm:$IMAGE_TAG)
CPU_TAGS=(-t ghcr.io/kalavai-net/comfyui-cpu:$IMAGE_TAG)

if [ "$PUSH_LATEST" = true ]; then
  CUDA_TAGS+=(-t ghcr.io/kalavai-net/comfyui-cuda:latest)
  ROCM_TAGS+=(-t ghcr.io/kalavai-net/comfyui-rocm:latest)
  CPU_TAGS+=(-t ghcr.io/kalavai-net/comfyui-cpu:latest)
fi

echo "Building ComfyUI version: $COMFYUI_VERSION"
echo "Pushing latest: $PUSH_LATEST"
echo "Image tag: ${IMAGE_TAG[@]}"
echo "CUDA tags: ${CUDA_TAGS[@]}"
echo "ROCM tags: ${ROCM_TAGS[@]}"
echo "CPU tags: ${CPU_TAGS[@]}"


docker buildx build --build-arg COMFYUI_VERSION=$COMFYUI_VERSION --push \
 "${CPU_TAGS[@]}" --platform=linux/amd64,linux/arm64 \
 -f src/Dockerfile_cpu src/

docker buildx build --build-arg COMFYUI_VERSION=$COMFYUI_VERSION --push \
  "${CUDA_TAGS[@]}" --platform=linux/amd64,linux/arm64 \
  -f src/Dockerfile_cuda src/

# docker buildx build --build-arg COMFYUI_VERSION=$COMFYUI_VERSION --push \
#   "${ROCM_TAGS[@]}" --platform=linux/amd64,linux/arm64 \
#   -f src/Dockerfile_rocm src/
