# The RTSP server. It is built from source, so that a new Go version can fix
# vulnerabilities in the Go standard library before MediaMTX has a release.
FROM golang:1.27.5-bookworm@sha256:d545147393d9f53226bb60624f0f53a6173493c9d3eb456ec800e15b9152036e AS build
ARG MEDIAMTX_VERSION=v1.23.0
ENV GOTOOLCHAIN=local CGO_ENABLED=0
RUN git clone --depth 1 --branch "$MEDIAMTX_VERSION" https://github.com/bluenviron/mediamtx /src
WORKDIR /src
RUN go generate ./... && go build -trimpath -ldflags="-s -w" -o /mediamtx .

FROM cgr.dev/chainguard/wolfi-base:latest@sha256:b21adfae7b9dbb0d111b082ad484b38ec007d86b3bdc5b67b2bdeafbeebb82d1

ENV SOURCE_URL='' \
    STREAM_NAME='stream' \
    FORCE_FFMPEG='true' \
    FFMPEG_INPUT_ARGS='' \
    FFMPEG_OUTPUT_ARGS='-c copy'

RUN apk upgrade --no-cache && apk add --no-cache bash ca-certificates-bundle 'ffmpeg-9.1>=9.1-r1'

COPY --from=build /mediamtx /bin/mediamtx
COPY server.yml /etc/mediamtx.yml
COPY start-relay.sh /

EXPOSE 8554

ENTRYPOINT [ "/bin/bash" ]
CMD ["/start-relay.sh"]
