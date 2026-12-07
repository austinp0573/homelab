ARG DARKHTTPD_VERSION=1.17

FROM alpine:3.23 AS builder

ARG DARKHTTPD_VERSION
# curl -fsSL https://raw.githubusercontent.com/emikulic/darkhttpd/v1.17/darkhttpd.c | sha256sum
ARG DARKHTTPD_SHA256=450280b0010ee689b1984d8258afcc37d3f43a2cd8825661d275f9744e1f3ce8

RUN apk add --no-cache gcc musl-dev fortify-headers binutils

RUN wget -q -O /tmp/darkhttpd.c \
      "https://raw.githubusercontent.com/emikulic/darkhttpd/v${DARKHTTPD_VERSION}/darkhttpd.c" \
    && echo "${DARKHTTPD_SHA256}  /tmp/darkhttpd.c" | sha256sum -c - \
    && gcc -Os -static-pie -fstack-protector-strong -D_FORTIFY_SOURCE=2 \
      -o /darkhttpd /tmp/darkhttpd.c \
    && strip --strip-all /darkhttpd \
    && mkdir -p -m 0755 /www

FROM scratch

ARG DARKHTTPD_VERSION

LABEL org.opencontainers.image.title="darkhttpd" \
      org.opencontainers.image.description="Minimal static HTTP server built from scratch" \
      org.opencontainers.image.version="${DARKHTTPD_VERSION}" \
      org.opencontainers.image.licenses="ISC"
#      org.opencontainers.image.source="https://example.com/owner/repo" # declare permanent source when forgejo public finalized

COPY --from=builder /darkhttpd /darkhttpd
COPY --from=builder /www /www

WORKDIR /www

USER 65534:65534

EXPOSE 8080

ENTRYPOINT ["/darkhttpd"]
CMD ["/www", "--port", "8080", "--no-listing", "--no-server-id", "--hide-dotfiles"]
