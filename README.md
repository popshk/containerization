# containerization

`notes` is a small Go service built as a multi-stage image. The scripts also run a SQL object-dependency graph.

## notes

`serve` listens on `:8080`.

- `GET /health` returns `ok` and the container hostname
- `GET /notes` prints `$DATA_DIR/notes.txt` (default `/data/notes.txt`)
- `POST /notes` appends a line to that file

`write` and `read` use the same file from the command line. `fetch <url>` performs an HTTP GET and prints the status and body.

The binary is compiled in `golang:1.25.14-bookworm` and copied into `debian:bookworm-20261123-slim`. The process runs as uid `10001`.

```bash
docker build -t containerization:1.0 app
docker run --rm -p 8080:8080 containerization:1.0
```

The same image is published as `popshk/containerization:1.0`.

```bash
docker run --rm -p 8080:8080 popshk/containerization:1.0
curl -s localhost:8080/health
```

## Graph UI

`scripts/04-run-sample.sh` clones [elisska/devops-helpers/sample-app](https://github.com/elisska/devops-helpers/tree/main/sample-app), builds it, and serves the CSV baked into the image at http://127.0.0.1:8050.

`scripts/05-bind-mount.sh` builds an image with entrypoint `python GraphAnalysis.py` and default argument `obj_dependency_data.csv`. It bind-mounts `data/obj_dependency_data2.csv` over `/app` and passes that filename as the argument. UI: http://127.0.0.1:8052.

In Object Name, choose **All values**. The control starts on ids 153 and 154, which these files do not contain, so the graph stays empty until then.

## Volume

`scripts/06-volume.sh` creates the volume `hw-share`, changes its owner to uid `10001`, then runs two containers from `containerization:1.0`: one `write`, one `read`.

## Network

`scripts/07-network.sh` creates the network `hw-net`, starts `notes-a` and `notes-b`, and from a third container on that network fetches `http://notes-a:8080/health`.

## Run everything

Docker Engine and the CLI.

```bash
chmod +x scripts/*.sh
./scripts/run-mandatory.sh
```

Each script also runs on its own.

Stop the containers:

```bash
docker rm -f sample-default sample-bind notes-a notes-b
docker network rm hw-net
docker volume rm hw-share
```
