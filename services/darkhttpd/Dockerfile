
FROM alpine:3.23 AS builder

RUN apk add --no-cache gcc musl-dev binutils

RUN wget -q -O /tmp/darkhttpd.c \
      https://raw.githubusercontent.com/emikulic/darkhttpd/v1.17/darkhttpd.c \
    && gcc -Os -static -o /darkhttpd /tmp/darkhttpd.c \
    && strip /darkhttpd

FROM scratch

COPY --from=builder /darkhttpd /darkhttpd

USER 65534:65534

EXPOSE 8803

ENTRYPOINT ["/darkhttpd", "/www", "--port", "8803", "--no-listing", "--no-server-id", "--hide-dotfiles"]
