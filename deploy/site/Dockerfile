# The Hirsel executable needs the same dynamic loader and glibc as the game server.
FROM ubuntu:24.04@sha256:168a88cc61bdd95c8f871e3903d4e0a525e340c2b28a70dadd6d1503ecc7c391

COPY --chmod=755 ramshoot-site /ramshoot-site
COPY srv /srv

WORKDIR /srv
USER 65534:65534
ENTRYPOINT ["/ramshoot-site", "--http-bind", "0.0.0.0:8080"]
