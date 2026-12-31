# SPDX-License-Identifier: LGPL-3.0-only
# SPDX-FileCopyrightText: Copyright (C) 2026 mplx <mplx@jennifer-lang.dev>
#
# The Jennifer website, as a container image.
#
# The base image is the interpreter itself, so the image is the site plus
# one vendored deck: no node, no static site generator. The pages are
# rendered by tengine at start-up and served by Jennifer's httpd engine.
#
#   scripts/vendor.sh
#   docker build -t jennifer-website .
#   docker run --rm -p 8080:8080 jennifer-website
#
# Behind a reverse proxy, hand it a Unix socket instead of a port:
#
#   docker run --rm -v /run/jennifer:/run/jennifer jennifer-website \
#       run bin/serve --addr unix:/run/jennifer/site.sock
#
FROM ghcr.io/jennifer-language/jennifer:0.31

ARG VERSION=dev
LABEL org.opencontainers.image.title="Jennifer website" \
      org.opencontainers.image.description="www.jennifer-lang.dev - served by Jennifer's own httpd engine" \
      org.opencontainers.image.url="https://www.jennifer-lang.dev" \
      org.opencontainers.image.source="https://github.com/jennifer-language/website" \
      org.opencontainers.image.licenses="LGPL-3.0-only" \
      org.opencontainers.image.base.name="ghcr.io/jennifer-language/jennifer:0.31" \
      org.opencontainers.image.version="${VERSION}"

# The base image runs as the unprivileged `jennifer` user (uid 10001); root is
# only borrowed to lay the site down under /srv.
USER root
WORKDIR /srv/website

COPY --chown=10001:10001 bin/ ./bin/
COPY --chown=10001:10001 src/ ./src/
# The highlighter's deck, which git does not carry: run scripts/vendor.sh first.
COPY --chown=10001:10001 vendor/ ./vendor/
COPY --chown=10001:10001 content/ ./content/
COPY --chown=10001:10001 templates/ ./templates/
COPY --chown=10001:10001 public/ ./public/
# Neither is needed to serve the site; they ride along so the image describes
# itself. The glob is deliberate: README.md is always here, while JENNIFER.md is
# a local development aid that a checkout may or may not carry, and a missing
# COPY source fails the build.
COPY --chown=10001:10001 *.md ./

# Fail the build rather than the container: the interpreter in this image has
# to accept every file the site runs, and every code sample it puts on a page.
# `enginecheck` covers what lint cannot: lint does not check the version
# pragmas, so an image too old to serve the site would otherwise build green
# and fail at start-up.
RUN set -eux; \
    chmod +x bin/serve bin/healthcheck bin/enginecheck; \
    jennifer lint src/*.j bin/serve bin/healthcheck bin/enginecheck content/backdrop.j content/examples/*.j; \
    jennifer run bin/enginecheck

USER jennifer
EXPOSE 8080

ENV HEALTHCHECK_URL="http://127.0.0.1:8080/healthz"
HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
    CMD ["jennifer", "run", "/srv/website/bin/healthcheck"]

# ENTRYPOINT is inherited from the base image: ["jennifer"].
CMD ["run", "/srv/website/bin/serve", "--addr", "0.0.0.0:8080", "--workers", "4"]
