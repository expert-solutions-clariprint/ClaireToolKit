FROM debian:trixie-slim AS builder
RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential zsh pkg-config libssl-dev zlib1g-dev libedit-dev
WORKDIR /tmp/compiler
RUN --mount=type=bind,from=compiler_src,target=/archive set -eu; \
    tar -xzf /archive/xlclaire-*.tgz --strip-components=1; \
    mkdir /opt/demo; ./configure --prefix=/opt/demo; make -j4; make install; \
    mkdir /opt/demo/bin; \
    ln -s /opt/demo/claire/claire-*/*/bin/claire /opt/demo/bin/claire
ENV PATH="/opt/demo/bin:${PATH}" CLAIRE_LIBS=/src
WORKDIR /src
COPY Zlib Zlib
COPY Sys Sys
COPY Openssl Openssl
COPY Http Http
RUN set -e; for mod in Zlib Sys Openssl Http; do (cd "$mod" && claire -s 6 6 -qonerror -os 3 -cls -ov -publish); done
COPY FastCgi/init.cl FastCgi/
COPY FastCgi/include FastCgi/include
COPY FastCgi/source FastCgi/source
RUN cd FastCgi && claire -s 6 6 -qonerror -os 3 -cls -ov -publish
COPY Wcl Wcl
RUN cd Wcl && claire -s 6 6 -qonerror -os 3 -cls -cm && cp Linux-*/Wcl /usr/local/bin/wcl-demo

FROM debian:trixie-slim AS runtime
RUN apt-get update && apt-get install -y --no-install-recommends libedit2 libssl3t64 libstdc++6 zlib1g && rm -rf /var/lib/apt/lists/*
COPY --from=builder /usr/local/bin/wcl-demo /usr/local/bin/
COPY FastCgi/demo/index.wcl /srv/demo/index.wcl
WORKDIR /srv/demo
USER 10001
CMD ["wcl-demo", "-wcl-fastcgi", "-cgi-port", "9000", "-fastcgi"]


# Only the integration test target compiles a second, distinguishable image.
FROM builder AS watch-builder
RUN cd Wcl && sed -i 's|FastCgi/params_to_env(p),|FastCgi/params_to_env(p), setenv("FCGI_TEST_VERSION=two"),|' source/cgi.cl && \
    claire -s 6 6 -qonerror -os 3 -cls -cm && cp Linux-*/Wcl /usr/local/bin/wcl-two

FROM runtime AS watch-test
COPY --from=watch-builder /usr/local/bin/wcl-two /usr/local/bin/
USER root
RUN mkdir /opt/watch && chown 10001 /opt/watch
USER 10001
CMD ["sh", "-ec", "cp /usr/local/bin/wcl-demo /opt/watch/server; exec /opt/watch/server -watch-dev -wcl-fastcgi -cgi-port 9000 -fastcgi"]

FROM scratch AS wcl-binary
COPY --from=builder /usr/local/bin/wcl-demo /wcl

FROM runtime AS linux-check
USER root
RUN apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
    systemd nginx apache2 curl util-linux procps && useradd --system --no-create-home --home-dir /srv/wcl \
    --gid www-data --shell /usr/sbin/nologin wcl
COPY --from=builder /usr/local/bin/wcl-demo /usr/local/bin/wcl
COPY FastCgi/deploy/debian/wcl.service /etc/systemd/system/
COPY FastCgi/deploy/debian/wcl.conf /etc/nginx/conf.d/
COPY FastCgi/deploy/debian/wcl-apache.conf /etc/apache2/sites-available/
RUN a2enmod proxy_fcgi && a2dissite 000-default && a2ensite wcl-apache && \
    sed -i '/^Listen 80$/d' /etc/apache2/ports.conf && echo 'ServerName localhost' >> /etc/apache2/apache2.conf
COPY FastCgi/deploy/debian/tests/index.wcl /srv/wcl/
COPY FastCgi/deploy/debian/tests/check.sh /check.sh
CMD ["sh", "/check.sh"]

FROM linux-check AS linux-load
RUN apt-get update && apt-get install -y --no-install-recommends python3
COPY FastCgi/deploy/debian/tests/load.py FastCgi/deploy/debian/tests/endurance.py /

# Debian guest for the isolated systemd boot test.
FROM linux-check AS boot-root
ARG TARGETARCH
RUN apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
    systemd-sysv udev initramfs-tools "linux-image-cloud-$TARGETARCH" && \
    rm -rf /var/lib/apt/lists/* && systemctl enable wcl.service nginx.service apache2.service
COPY FastCgi/deploy/debian/tests/boot.service /etc/systemd/system/
COPY FastCgi/deploy/debian/tests/boot.sh /boot-check.sh
RUN systemctl enable boot.service

# Reuse the same compiler and published dependencies for Casper.
FROM builder AS casper-builder
RUN cd Wcl && claire -s 6 6 -qonerror -os 3 -cls -ov -publish
COPY Casper/init.cl Casper/
COPY Casper/source Casper/source
RUN cd Casper && claire -s 6 6 -qonerror -os 3 -cls -cm && cp Linux-*/Casper /usr/local/bin/casper

FROM runtime AS casper-test-base
USER root
RUN apt-get update && apt-get install -y --no-install-recommends python3 iproute2
COPY --from=casper-builder /usr/local/bin/casper /usr/local/bin/
WORKDIR /srv/casper

FROM casper-test-base AS casper-load
COPY Casper/tests /srv/casper/
USER 10001

FROM casper-builder AS casper-schedule-builder
COPY Casper/tests/load/schedule.h Casper/include/
COPY Casper/tests/load/instrument.sh Casper/
RUN cd Casper && sh instrument.sh && claire -s 6 6 -qonerror -os 3 -cls -cm && cp Linux-*/Casper /usr/local/bin/casper-probe

FROM casper-load AS casper-schedule
COPY --from=casper-schedule-builder /usr/local/bin/casper-probe /usr/local/bin/

FROM casper-test-base AS casper-apache
RUN apt-get update && apt-get install -y --no-install-recommends apache2 apache2-dev
COPY Wcl/cgi/mod_wcl.c /tmp/
RUN cd /tmp && apxs -c mod_wcl.c && cp .libs/mod_wcl.so /usr/lib/apache2/modules/
COPY Casper/tests /srv/casper/
USER 10001

FROM runtime AS demo
