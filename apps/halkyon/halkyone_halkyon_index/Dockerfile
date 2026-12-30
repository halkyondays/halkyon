# The index's image: studysets published on Halkyon's instances, kept, vouched for and
# searched (the README). Built from the repository root (the build context), where the
# workspace's root pubspec and lockfile live:
#
#   docker build -f apps/halkyon/halkyone_halkyon_index/Dockerfile .
#
# A program of its own, beside a Halkyon server or without one: it knows nobody and needs
# no database, only a folder.

# ── Build stage: compile the index to a native executable ─────────────────────────
FROM dart:3.13.4 AS build
WORKDIR /app
COPY pubspec.yaml pubspec.lock ./
COPY tool/workspace_only.sh tool/
COPY apps/halkyon/halkyone_halkyon_index apps/halkyon/halkyone_halkyon_index
COPY apps/halkyon/halkyone_halkyon_distribution apps/halkyon/halkyone_halkyon_distribution
COPY packages/halkyone_federation packages/halkyone_federation

# The workspace root with only the index and what it is built on.
RUN sh tool/workspace_only.sh apps/halkyon/halkyone_halkyon_index apps/halkyon/halkyone_halkyon_distribution packages/halkyone_federation
RUN dart pub get
WORKDIR /app/apps/halkyon/halkyone_halkyon_index
RUN dart build cli --target bin/index.dart --output build

# ── Runtime stage ─────────────────────────────────────────────────────────────────
# Ubuntu 24.04 as the server's, with CA certificates for the instances' HTTPS.
FROM ubuntu:24.04
RUN apt-get update \
 && apt-get install -y --no-install-recommends ca-certificates \
 && rm -rf /var/lib/apt/lists/*
WORKDIR /app

COPY --from=build /app/apps/halkyon/halkyone_halkyon_index/build/bundle/ ./

# An unprivileged user of its own (the curator's is 10001). The folder it writes into
# belongs to it, which a new volume mounted there takes over.
RUN useradd --system --uid 10002 --no-create-home --shell /usr/sbin/nologin index \
 && mkdir /data \
 && chown index /data
USER index
EXPOSE 8080

ENTRYPOINT ["./bin/index"]
CMD []
