#!/usr/bin/env bash
set -euo pipefail

# --- Defaults (override via env or flags) ---
IMAGE="${IMAGE:-cookie-strip-proxy:latest}"
NAME="${NAME:-cookie-strip-proxy}"
PORT="${PORT:-8080}"
OUT_DIR="${OUT_DIR:-./mitmproxy-ca}"
VOLUME_NAME="${VOLUME_NAME:-cookie-strip-proxy-data}"

# --- Flags: -p port -n name -i image -o out_dir -v volume ---
usage() {
  cat <<EOF
Usage: $0 [-p PORT] [-n NAME] [-i IMAGE] [-o OUT_DIR] [-v VOLUME_NAME]
Defaults:
  IMAGE=$IMAGE
  NAME=$NAME
  PORT=$PORT
  OUT_DIR=$OUT_DIR
  VOLUME_NAME=$VOLUME_NAME
EOF
}

while getopts ":p:n:i:o:v:h" opt; do
  case "$opt" in
    p) PORT="$OPTARG" ;;
    n) NAME="$OPTARG" ;;
    i) IMAGE="$OPTARG" ;;
    o) OUT_DIR="$OPTARG" ;;
    v) VOLUME_NAME="$OPTARG" ;;
    h) usage; exit 0 ;;
    \?) echo "Invalid option -$OPTARG" >&2; usage; exit 1 ;;
  esac
done

echo ">>> Building image: $IMAGE"
docker build -t "$IMAGE" .

echo ">>> Ensuring data volume exists: $VOLUME_NAME"
docker volume create "$VOLUME_NAME" >/dev/null

# Stop/remove an existing container with the same name
if docker ps -a --format '{{.Names}}' | grep -q "^${NAME}\$"; then
  echo ">>> Removing existing container: $NAME"
  docker rm -f "$NAME" >/dev/null || true
fi

echo ">>> Starting container: $NAME (port $PORT -> 8080)"
docker run -d \
  --name "$NAME" \
  -p "${PORT}:8080" \
  -v "${VOLUME_NAME}:/home/mitmproxy/.mitmproxy" \
  "$IMAGE" >/dev/null

CA_PATH_IN_CONTAINER="/home/mitmproxy/.mitmproxy/mitmproxy-ca.pem"

echo ">>> Waiting for CA to be generated inside container..."
# Wait up to ~30s for mitmproxy to write the CA (usually ~1–3s)
for i in $(seq 1 30); do
  if docker exec "$NAME" test -f "$CA_PATH_IN_CONTAINER"; then
    break
  fi
  sleep 1
  if [ "$i" -eq 30 ]; then
    echo "ERROR: Timed out waiting for CA file at $CA_PATH_IN_CONTAINER" >&2
    docker logs "$NAME" || true
    exit 1
  fi
done

echo ">>> Creating output directory: $OUT_DIR"
mkdir -p "$OUT_DIR"

echo ">>> Copying CA to host..."
docker cp "${NAME}:${CA_PATH_IN_CONTAINER}" "${OUT_DIR}/mitmproxy-ca.pem"

# Optionally export DER for Windows/iOS profiles that prefer DER format
if command -v openssl >/dev/null 2>&1; then
  echo ">>> Creating DER version of CA (optional)"
  openssl x509 -in "${OUT_DIR}/mitmproxy-ca.pem" -outform der -out "${OUT_DIR}/mitmproxy-ca.der" >/dev/null 2>&1 || true
else
  echo ">>> 'openssl' not found; skipping DER export."
fi

chmod 644 "${OUT_DIR}/mitmproxy-ca.pem" || true
[ -f "${OUT_DIR}/mitmproxy-ca.der" ] && chmod 644 "${OUT_DIR}/mitmproxy-ca.der" || true

echo ">>> Done!"
echo
echo "Container:   $NAME"
echo "Image:       $IMAGE"
echo "Proxy port:  $PORT"
echo "CA (PEM):    ${OUT_DIR}/mitmproxy-ca.pem"
[ -f "${OUT_DIR}/mitmproxy-ca.der" ] && echo "CA (DER):    ${OUT_DIR}/mitmproxy-ca.der"
echo
echo "Next steps:"
echo "  1) Trust the CA in your OS/browser:"
echo "     - macOS: Keychain Access -> System -> Certificates -> import the PEM and set 'Always Trust'."
echo "     - Windows: mmc.exe -> Certificates (Local Computer) -> Trusted Root CAs -> import the DER."
echo "     - Linux: system/Firefox cert store (varies by distro)."
echo "  2) Configure your client/app to use the proxy at http://localhost:${PORT}"
echo "  3) (Optional) Visit http://mitm.it through the proxy for platform-specific installers."
