FROM golang:1.26-alpine AS source

RUN apk add --no-cache git

ENV FRP_VERSION 0.72.0

RUN git clone --depth 1 --branch v${FRP_VERSION} https://github.com/fatedier/frp.git /frp

FROM node:24-alpine AS dashboard

COPY --from=source /frp/web /web
RUN cd /web && npm ci && npm run build --workspace frps

FROM source AS build

ENV CGO_ENABLED=0

COPY --from=dashboard /web/frps/dist /frp/web/frps/dist
RUN cd /frp && go build -trimpath -ldflags "-s -w" -tags frps -o bin/frps ./cmd/frps

ADD ./plugins /src
RUN cd /src/portmanager && go build
RUN cd /src/acmeproxy && go mod tidy && go build
RUN cd /src/linknotifier && go mod tidy && go build

FROM alpine:latest
MAINTAINER luka.cehovin@gmail.com

ENV GOTEMP_VERSION 3.5.0

RUN apk add --no-cache wget ca-certificates tar runit

RUN wget https://github.com/hairyhenderson/gomplate/releases/download/v${GOTEMP_VERSION}/gomplate_linux-amd64-slim -O /usr/local/bin/gotemp && \
    chmod +x /usr/local/bin/gotemp

COPY --from=build /frp/bin/frps /usr/local/bin/
COPY --from=build /src/portmanager/portmanager /usr/local/bin/
COPY --from=build /src/acmeproxy/acmeproxy /usr/local/bin/
COPY --from=build /src/linknotifier/linknotifier /usr/local/bin/
COPY start_runit /sbin/
COPY etc /etc/

VOLUME /data

EXPOSE 80 443 7000 7001 7500 30000-30900

CMD ["/sbin/start_runit"]

