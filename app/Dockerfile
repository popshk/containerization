FROM golang:1.25.14-bookworm AS build

WORKDIR /src

COPY go.mod ./
COPY *.go ./

RUN CGO_ENABLED=0 GOOS=linux go build -trimpath -ldflags="-s -w" -o /out/notes .

FROM debian:bookworm-20261123-slim

RUN groupadd --system --gid 10001 app \
    && useradd --system --uid 10001 --gid app --home-dir /data --no-create-home app \
    && mkdir -p /data \
    && chown app:app /data

COPY --from=build /out/notes /usr/local/bin/notes

USER app

EXPOSE 8080

ENTRYPOINT ["notes"]
CMD ["serve"]
