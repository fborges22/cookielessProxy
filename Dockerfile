FROM mitmproxy/mitmproxy:latest
COPY strip_cookies.py /addons/strip_cookies.py
EXPOSE 8080
ENTRYPOINT ["mitmdump", "-s", "/addons/strip_cookies.py", "-p", "8080", "--set", "block_global=false"]
