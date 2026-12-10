# Sandbox image for the Pi coding agent (https://pi.dev).
#
# Pi has no built-in sandbox and runs with the permissions of whoever starts it,
# so it runs only inside this container. Based on Pi's containerization guide.
#
# Build:   pibox-build            (add --no-cache to force a fresh Pi install)
# Run:     pibox                  (from the repo Pi should work on)
#
# Logins and settings live in the `pi-agent-home` Docker volume, never in this file.
# To add a Pi extension, add a line such as `RUN pi install npm:<package>` and rebuild.

FROM node:24-bookworm-slim

RUN apt-get update \
  && apt-get install -y --no-install-recommends bash ca-certificates git ripgrep \
  && rm -rf /var/lib/apt/lists/*

RUN npm install -g --ignore-scripts @earendil-works/pi-coding-agent

WORKDIR /workspace
ENTRYPOINT ["pi"]
