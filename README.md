# AWS Emulator Docker image

This image runs [AWS Emulator](https://github.com/aws/aws-emulator) locally and includes the AWS CLI v2.
It supports `linux/amd64` and `linux/arm64`.

## Usage

Start the container using either Docker Hub or GitHub Container Registry.
Authentication is disabled, so keep the published port bound to localhost.

```bash
docker run -d --rm --name aws-emulator -p 127.0.0.1:4566:4566 sunaoka/aws-emulator:latest
# or
docker run -d --rm --name aws-emulator -p 127.0.0.1:4566:4566 ghcr.io/sunaoka/aws-emulator:latest
```

Wait for the health endpoint to return `ok`, then use the AWS CLI inside the container.

```bash
curl -fsS --retry 30 --retry-delay 1 --retry-all-errors http://127.0.0.1:4566/__admin/health
docker exec aws-emulator aws s3 ls
```

To connect from an application on the host, use the following settings in your local development environment.

```bash
export AWS_ENDPOINT_URL=http://127.0.0.1:4566
export AWS_DEFAULT_REGION=us-east-1
export AWS_ACCESS_KEY_ID=test
export AWS_SECRET_ACCESS_KEY=test
```

Stop and remove the container when you are done.

```bash
docker stop aws-emulator
```

## Docker Compose

Save the following as `compose.yaml`.
Place any [initialization scripts](#initialization-scripts) in a `ready.d` directory next to `compose.yaml`.
If you don't need startup scripts, omit the `volumes` section.

```yaml
services:
  aws-emulator:
    image: sunaoka/aws-emulator:latest
    ports:
      - "127.0.0.1:4566:4566"
    volumes:
      - ./ready.d:/home/emulator/init/ready.d:ro
```

Start the service, wait for the image's built-in health check to pass, and list S3 buckets.

```bash
docker compose up --wait
docker compose exec aws-emulator aws s3 ls
```

Use `http://aws-emulator:4566` from other services on the same Compose network and `http://127.0.0.1:4566` from the host.

Stop and remove the service when you are done.

```bash
docker compose down
```

## Initialization scripts

Mount a directory at `/home/emulator/init/ready.d` to create resources on startup.
The container runs each `*.sh` file with Bash in filename order after AWS Emulator is ready.
The HTTP endpoint starts accepting requests only after all scripts succeed.

Initialization scripts run as a non-root user (UID 1000). Make sure this user can read the mounted scripts.

The image includes the following tools for initialization scripts.

- AWS CLI v2 (`aws`)
- JSON processing (`jq`)
- Archive and compression utilities (`gzip`, `tar`, `unzip`, `zip`)
- File search and batch processing (`find`, `xargs`)
- HTTP client (`curl`)

For example, create `ready.d/01-create-bucket.sh` with the following contents.

```bash
#!/bin/bash
set -euo pipefail

aws s3 mb s3://example-bucket
```

Start a new container with the directory mounted read-only.

```bash
docker run -d --rm --name aws-emulator \
  -p 127.0.0.1:4566:4566 \
  -v "${PWD}/ready.d:/home/emulator/init/ready.d:ro" \
  sunaoka/aws-emulator:latest
```

## Container image

Use `latest` or a version tag such as `1.0.1376`. Version tags omit the RPM release number.

- [GitHub Container Registry](https://github.com/sunaoka/docker-aws-emulator/pkgs/container/aws-emulator)
- [Docker Hub](https://hub.docker.com/r/sunaoka/aws-emulator)

## GitHub

- [sunaoka/docker-aws-emulator](https://github.com/sunaoka/docker-aws-emulator)
