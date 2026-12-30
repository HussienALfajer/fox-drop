# The tools of the map build (architecture §7.2, infra/maps/build.sh): the
# pmtiles CLI, built from its pinned module, which extracts Azaz's region from
# a Protomaps daily build by range requests, and curl for the glyphs and the
# sprite.
FROM golang:1.27-alpine@sha256:8a75a689dd0c842764e6df05ff6d8a06fd2c2824f3668352f747bef28e6b39fa AS pmtiles
RUN CGO_ENABLED=0 go install github.com/protomaps/go-pmtiles@v1.31.2

FROM debian:trixie-slim@sha256:faa19aad47c2bab02ff384beff2e98af8a452d6a089015a639b502e123d48979
RUN apt-get update \
  && apt-get install --yes --no-install-recommends ca-certificates curl \
  && rm -rf /var/lib/apt/lists/*
COPY --from=pmtiles /go/bin/go-pmtiles /usr/local/bin/pmtiles
COPY build.sh style*.json /maps/
COPY sprites /maps/sprites
