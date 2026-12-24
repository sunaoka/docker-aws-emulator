#!/bin/bash

set -euo pipefail

# Start AWS Emulator in the background with authentication disabled.
aws-emulator --auth off &

# Wait for the certificate and a successful health check.
start=${SECONDS}
while [ ! -s "${AWS_CA_BUNDLE}" ] || ! curl -fs --cacert "${AWS_CA_BUNDLE}" "${AWS_ENDPOINT_URL}/__admin/health" >/dev/null; do
  if (( SECONDS - start >= EMULATOR_STARTUP_TIMEOUT )); then
    echo "AWS Emulator did not become ready within ${EMULATOR_STARTUP_TIMEOUT} seconds. Abort!" >&2
    exit 1
  fi
  sleep 1
done

# Run scripts in ready.d in filename order.
for script in /home/emulator/init/ready.d/*.sh; do
  [ -f "${script}" ] || continue
  bash "${script}"
done

# The certificate only covers localhost, so forward incoming HTTP requests to HTTPS inside the container. Accept requests only after all scripts succeed.
socat "TCP-LISTEN:${EMULATOR_HTTP_PORT},reuseaddr,fork" "OPENSSL:${EMULATOR_BIND_ADDRESS}:${EMULATOR_DATA_PORT},commonname=localhost,cafile=${AWS_CA_BUNDLE}" &

# Exit the container when either AWS Emulator or socat exits.
wait -n
