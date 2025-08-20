# 🍪 Cookie-Strip Proxy 🍪

A lightweight Dockerized [mitmproxy](https://mitmproxy.org/) setup that acts as an **HTTP/HTTPS proxy** while **removing all cookies**:

- Strips all `Cookie` headers from **client → server** requests.
- Strips all `Set-Cookie` headers from **server → client** responses.

This ensures no cookies are sent upstream or set on the client, providing a clean, cookie-free browsing or API environment.

---

## Features

- Works for both **HTTP** and **HTTPS** traffic.
- Built on [mitmproxy](https://mitmproxy.org/) with a simple Python addon.
- CA certificate handling automated via `deploy.sh`.
- Runs in Docker for portability and isolation.
- Persistent CA across container restarts (via Docker volume).

---

## Requirements

- [Docker](https://docs.docker.com/get-docker/)
- [openssl](https://www.openssl.org/) (optional, to generate a `.der` format CA certificate)

---

## Quick Start

### 1. Deploy the proxy

```bash
./deploy.sh
````

This script will:

1. Build the Docker image.
2. Start the container (default port `8080`).
3. Copy the generated **CA certificate** to `./mitmproxy-ca/mitmproxy-ca.pem`.
4. (Optionally) export a `.der` version if `openssl` is available.

---

### 2. Trust the CA certificate

To intercept HTTPS, you must trust the mitmproxy root CA:

* **macOS**: Open **Keychain Access** → System → Certificates → Import `mitmproxy-ca.pem` → Set to **Always Trust**.
* **Linux**: Copy to `/usr/local/share/ca-certificates/` and run `update-ca-certificates`, or import into your browser manually.
* **Windows**: Run `mmc.exe` → Add Snap-in → Certificates (Local Computer) → Trusted Root Certification Authorities → Import `mitmproxy-ca.der`.
* **Mobile (iOS/Android)**: Visit [http://mitm.it](http://mitm.it) while using the proxy to install the CA directly.

---

### 3. Configure your client or browser

Set the proxy to:

```
HTTP Proxy:  http://localhost:8080
HTTPS Proxy: http://localhost:8080
```

---

## Usage Notes

* Without trusting the CA, HTTPS traffic will tunnel through unmodified (cookies will **not** be stripped).

* The CA is persisted in the Docker volume `cookie-strip-proxy-data`.
  To rotate the CA, remove the container and volume:

  ```bash
  docker rm -f cookie-strip-proxy
  docker volume rm cookie-strip-proxy-data
  ./deploy.sh
  ```

* For troubleshooting, view logs:

  ```bash
  docker logs -f cookie-strip-proxy
  ```

---

## Project Structure

```
.
├── Dockerfile            # Builds the proxy image
├── strip_cookies.py      # mitmproxy addon that strips cookies
├── deploy.sh             # Deployment script
└── README.md             # This file
```

---

## Security Considerations

* This proxy performs TLS interception. Use only in **controlled environments** where you trust all traffic.
* Do **not** expose the proxy to the public internet without strict access controls.

---

## License

MIT License. See [LICENSE](LICENSE) for details.