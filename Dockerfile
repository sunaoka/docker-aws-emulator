# syntax=docker/dockerfile:1
# check=skip=SecretsUsedInArgOrEnv;error=true
FROM public.ecr.aws/amazonlinux/amazonlinux:2023-minimal

ARG AWS_EMULATOR_VERSION=1.0.1388.1

RUN <<'EOT' sh -ex
  mkdir /home/emulator
  chown 1000 /home/emulator

  rpm_version="${AWS_EMULATOR_VERSION%.*}-${AWS_EMULATOR_VERSION##*.}"
  rpm -i "https://downloads.aws.com/aws-emulator/packages/aws-emulator/LTS/aws-emulator-${rpm_version}-$(uname -m).rpm"

  dnf install -y \
      awscli-2 \
      findutils \
      gzip \
      jq \
      socat \
      tar \
      unzip \
      zip
  dnf clean all

  exit 0
EOT

ENV HOME=/home/emulator

# AWS Emulator
ENV EMULATOR_BIND_ADDRESS=127.0.0.1
ENV EMULATOR_DATA_PORT=9297
ENV EMULATOR_TELEMETRY=off

# docker-entrypoint.sh
ENV EMULATOR_HTTP_PORT=4566
ENV EMULATOR_STARTUP_TIMEOUT=30

# AWS CLI
ENV AWS_ENDPOINT_URL=https://${EMULATOR_BIND_ADDRESS}:${EMULATOR_DATA_PORT}
ENV AWS_CONFIG_FILE=${HOME}/.aws/emulator/${EMULATOR_DATA_PORT}/config
ENV AWS_CA_BUNDLE=${HOME}/.aws/emulator/${EMULATOR_DATA_PORT}/ca.pem
ENV AWS_EC2_METADATA_DISABLED=true
ENV AWS_DISABLE_HOST_PREFIX_INJECTION=true
ENV AWS_DEFAULT_REGION=us-east-1
ENV AWS_REGION=${AWS_DEFAULT_REGION}

ENV AWS_ACCESS_KEY_ID=test
ENV AWS_SECRET_ACCESS_KEY=test

USER 1000

WORKDIR /home/emulator

HEALTHCHECK --interval=2s --timeout=5s --retries=30 CMD curl -fsS "http://127.0.0.1:${EMULATOR_HTTP_PORT}/__admin/health" || exit 1

COPY --link --chmod=755 docker-entrypoint.sh /

ENTRYPOINT ["/docker-entrypoint.sh"]
