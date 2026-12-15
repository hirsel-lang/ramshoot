# The landing page, icons, and install.sh, served by the static
# site_server Hirsel binary. The game server owns ramshoot.hirsel.ai and replays
# every page path here with fly-replay, so this app answers on any Host.
FROM scratch

COPY --chmod=755 ramshoot-site /ramshoot-site
COPY srv /srv

WORKDIR /srv
USER 65534:65534
ENTRYPOINT ["/ramshoot-site", "--http-bind", "0.0.0.0:8080"]
