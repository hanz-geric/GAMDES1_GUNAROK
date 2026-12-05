# Gunarok Room-Code Relay Server (Docker / Fly.io / VPS)
FROM barichello/godot-ci:4.3

WORKDIR /app
COPY relay_core.gd /app/relay_core.gd
COPY gunarok_relay.gd /app/gunarok_relay.gd

ENV PORT=7778
EXPOSE 7778/udp

CMD ["godot", "--headless", "--script", "/app/gunarok_relay.gd"]
