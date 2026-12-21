# syntax=docker/dockerfile:1
# Image de validation ClaireToolKit sous Linux (Debian trixie).
# Construit la toolchain Claire depuis la release publique, publie les modules
# du dépôt puis exécute le runner de tests complet (unitaires + intégration via
# docker-compose.yml).
ARG DEBIAN_BASE_IMAGE=debian:trixie-slim
FROM ${DEBIAN_BASE_IMAGE}

ARG DEBIAN_FRONTEND=noninteractive
ARG CLAIRE_VERSION=v3.7.8
ARG CLAIRE_TARBALL_URL=https://github.com/expert-solutions-clariprint/Claire/releases/download/v3.7.8/xlclaire-v3.7.8.tgz

ENV CLAIRE_PREFIX=/opt

RUN set -eux; \
    apt-get update; \
    apt-get install -y --no-install-recommends \
        ca-certificates curl unzip xz-utils build-essential pkg-config zsh \
        autoconf automake libtool \
        zlib1g-dev libssl-dev libmariadb-dev libgd-dev libpq-dev \
        apache2-dev apache2; \
    rm -rf /var/lib/apt/lists/*

# 1) Construire et installer la toolchain Claire
RUN set -eux; \
    mkdir -p /tmp/claire-src; cd /tmp/claire-src; \
    curl -fsSL "$CLAIRE_TARBALL_URL" -o claire.tgz; \
    tar -xzf claire.tgz; \
    cd "xlclaire-v${CLAIRE_VERSION#v}"; \
    ./configure --prefix="$CLAIRE_PREFIX"; \
    make -j"$(nproc)"; \
    make install; \
    CLAIRE_BIN="$(find "$CLAIRE_PREFIX/claire/claire-v${CLAIRE_VERSION#v}" -type f -path '*/bin/claire' -print -quit)"; \
    test -n "$CLAIRE_BIN"; \
    ln -sf "$CLAIRE_BIN" /usr/local/bin/claire; \
    rm -rf /tmp/claire-src

WORKDIR /opt/clairetoolkit
COPY . /opt/clairetoolkit

RUN chmod +x ./build.sh ./scripts/run-tests.sh && ./build.sh

ENV CLAIRE_LIBS=/opt/clairetoolkit

CMD ["./scripts/run-tests.sh"]
