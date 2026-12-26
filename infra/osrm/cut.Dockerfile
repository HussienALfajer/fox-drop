# The tools the OSRM data build needs besides OSRM (architecture §7.1): curl
# downloads the Syria extract and osmium cuts V1's region from it. The OSRM
# image is Alpine, which has no osmium-tool package.
FROM debian:trixie-slim@sha256:faa19aad47c2bab02ff384beff2e98af8a452d6a089015a639b502e123d48979

RUN apt-get update \
  && apt-get install --yes --no-install-recommends ca-certificates curl osmium-tool \
  && rm -rf /var/lib/apt/lists/*
