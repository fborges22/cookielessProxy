from mitmproxy import http

def request(flow: http.HTTPFlow) -> None:
    # Remove Cookie headers from client -> upstream
    # (case-insensitive dict, but we delete exact keys)
    for key in list(flow.request.headers.keys()):
        if key.lower() in ("cookie", "cookie2"):
            del flow.request.headers[key]

def response(flow: http.HTTPFlow) -> None:
    # Remove Set-Cookie headers from upstream -> client
    # Header can appear multiple times; mitmproxy folds by default
    # Delete the header entirely to drop all cookies
    for key in list(flow.response.headers.keys()):
        if key.lower() == "set-cookie":
            del flow.response.headers[key]
