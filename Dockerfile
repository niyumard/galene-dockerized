# syntax=docker/dockerfile:1

FROM --platform=$BUILDPLATFORM golang:1.24-alpine AS builder

ARG TARGETOS
ARG TARGETARCH

WORKDIR /src

COPY go.mod go.sum ./
RUN go mod download && go mod verify

COPY . .

RUN CGO_ENABLED=0 GOOS=${TARGETOS} GOARCH=${TARGETARCH} \
    go build -trimpath -ldflags='-s -w' -o /out/galene . && \
    CGO_ENABLED=0 GOOS=${TARGETOS} GOARCH=${TARGETARCH} \
    go build -trimpath -ldflags='-s -w' -o /out/galenectl ./galenectl

FROM alpine:3.21

LABEL org.opencontainers.image.title="Galene" \
      org.opencontainers.image.description="The Galene videoconferencing server" \
      org.opencontainers.image.licenses="MIT"

RUN apk add --no-cache ca-certificates && \
    addgroup -g 1000 galene && \
    adduser -D -u 1000 -G galene -h /galene -s /sbin/nologin galene && \
    mkdir -p /galene/data /galene/groups /galene/recordings /galene/static && \
    chown -R galene:galene /galene

COPY --from=builder /out/galene /usr/local/bin/galene
COPY --from=builder /out/galenectl /usr/local/bin/galenectl
COPY --chown=galene:galene static/ /galene/static/

WORKDIR /galene
USER galene:galene

# 8443/tcp: HTTPS/HTTP web & WebSocket server
# 1194/tcp & 1194/udp: built-in TURN server
EXPOSE 8443/tcp 1194/tcp 1194/udp

ENTRYPOINT ["/usr/local/bin/galene"]
CMD []
