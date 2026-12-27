# syntax=docker/dockerfile:1
#
# Rincoin Core (rincoind and rincoin-cli) from a published release of github.com/Rin-coin/rincoin.
#
# The digest of each tarball is pinned here and checked against the downloaded bytes, so a
# replaced release asset fails the build instead of quietly producing a different node. The
# plain linux-gnu archives are used, not the -ubuntu24 ones, so the binaries run on Debian.
#
#   docker buildx build --platform linux/amd64,linux/arm64 .

ARG DEBIAN_IMAGE=debian:bookworm-slim

FROM ${DEBIAN_IMAGE} AS fetch
ARG TARGETARCH
ARG RIN_RELEASE_BASE=https://github.com/Rin-coin/rincoin/releases/download
ARG RIN_VERSION=1.2.1
ARG RIN_SHA256_AMD64=9362ac385f40cce53d375b0603d356a5f085b33ba2a4b1837099778120d4fde2
ARG RIN_SHA256_ARM64=956637c3dc8c906e3a4028e535a6ac146363f8449ef2ffb16056596de6f25a08

RUN apt-get update \
 && apt-get install -y --no-install-recommends ca-certificates curl \
 && rm -rf /var/lib/apt/lists/*

WORKDIR /fetch
RUN set -eu; \
    case "${TARGETARCH}" in \
        amd64) host=x86_64-linux-gnu; want="${RIN_SHA256_AMD64}" ;; \
        arm64) host=aarch64-linux-gnu; want="${RIN_SHA256_ARM64}" ;; \
        *) echo "No Rincoin release for ${TARGETARCH}" >&2; exit 1 ;; \
    esac; \
    tarball="rincoin-${RIN_VERSION}-${host}.tar.gz"; \
    curl -fsSL -O "${RIN_RELEASE_BASE}/v${RIN_VERSION}/${tarball}"; \
    echo "${want}  ${tarball}" | sha256sum -c -; \
    tar -xzf "${tarball}"; \
    tar -tzf "${tarball}" | head -n 40; \
    daemon="$(find . -name rincoind -type f | head -n1)"; \
    test -n "${daemon}" || { echo "No rincoind in ${tarball}" >&2; exit 1; }; \
    bin="$(dirname "${daemon}")"; \
    install -D -m 0755 "${bin}/rincoind" /out/usr/local/bin/rincoind; \
    install -D -m 0755 "${bin}/rincoin-cli" /out/usr/local/bin/rincoin-cli-bin

FROM ${DEBIAN_IMAGE}
ARG RIN_VERSION
LABEL org.opencontainers.image.title="Rincoin Core" \
      org.opencontainers.image.version="${RIN_VERSION}" \
      org.opencontainers.image.source="https://github.com/cdonnachie/rincoin-core-docker" \
      org.opencontainers.image.licenses="MIT"

RUN apt-get update \
 && apt-get install -y --no-install-recommends tini \
 && rm -rf /var/lib/apt/lists/*

COPY --from=fetch /out/ /
# Fails the build if the release binaries need libraries this Debian does not have
RUN rincoind -version | head -n1 && rincoin-cli-bin -version | head -n1
COPY --chmod=0755 entrypoint.sh /usr/local/bin/entrypoint.sh
# rincoin-cli is a wrapper that supplies -datadir; the real program is rincoin-cli-bin.
COPY --chmod=0755 rincoin-cli.sh /usr/local/bin/rincoin-cli

ENV RIN_DATA=/data/rincoin \
    HOME=/data
# P2P and RPC
EXPOSE 9555 9556
USER 1000:1000
ENTRYPOINT ["/usr/bin/tini", "--", "/usr/local/bin/entrypoint.sh"]
