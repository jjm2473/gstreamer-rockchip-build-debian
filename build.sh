docker buildx build --platform linux/arm64 --target export --output type=local,dest=./debs -f Dockerfile .
