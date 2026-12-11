# Docker rules (docker, release)

Conventions for running things in the **local** Docker daemon, plus the **Hard stops** both agents must never cross.

## Contract with the repository

The values come from the Delivery table of `.ai/project/profile.md`. This file and the `docker` and `release` agents refer to them as placeholders:

| Placeholder | Profile row | Example |
|-------------|-------------|---------|
| `<dockerfile>`, `<context>` | Dockerfile and build context | `deploy/docker/Dockerfile`, repository root |
| `<image-repo>` | Image repository | `shop-web` |
| `<container-prefix>` | Container name prefix | `shop-web` |
| `<label-ns>` | Label namespace (reverse DNS, lowercase) | `dev.shop-web` |
| `<container-port>` | Container port | `8080` |
| `<health-path>` | Health path | `/health` |

Smoke URLs: the health path, plus any page the story, tech spec or plan names. A row that is empty or `TODO` in the profile stops `release` (`state: blocked`) and the user is told to complete it with `project-setup` (amend). `.dockerignore` lives next to the build context.

The agents run Docker; they do not author these files. Adding or changing a Dockerfile is development work and goes through the `orchestrator`. If the Dockerfile is missing, `release` stops (`state: blocked`) and says so.

Dockerfile expectations: multi-stage build, pinned base image tags (never `latest`), non-root `USER`, `EXPOSE` matches the container port.

## Names and labels

| Item | Value |
|------|-------|
| Image repository | `<image-repo>` |
| Image tags | `pr-<N>` (moves with each deployment) and `pr-<N>-<short>` (the commit; immutable, and what containers run). The PR number is part of both so two PRs on the same commit never share a tag. |
| Container name | `<container-prefix>-pr-<N>` |

Every image and container created by these agents carries labels:

| Label | Value |
|-------|-------|
| `<label-ns>.managed-by` | `release` or `docker` |
| `<label-ns>.pr` | PR number |
| `<label-ns>.sha` | full head commit SHA |
| `<label-ns>.work-item` | `WI-NNN` (omit if none) |

Labels are how the agents find what they own:

```
docker ps -a --filter label=<label-ns>.managed-by --format '{{.Names}}\t{{.Label "<label-ns>.pr"}}\t{{.Status}}\t{{.Ports}}'
docker images --filter label=<label-ns>.managed-by
```

Containers inherit the labels of their image. Remove tagged images by `repo:tag` (`--format '{{.Repository}}:{{.Tag}}'`), not by ID: an image with two tags cannot be removed by ID without `-f`, and `docker images -q` lists the same ID once per tag. The exception is an untagged (`<none>`) image that carries the labels: list it with `docker images --filter dangling=true --filter label=<label-ns>.managed-by -q` and remove it by ID. Never use `docker rmi -f`. Without it Docker refuses to delete an image that a container still uses (removing one of several tags only untags it), which is the safety net.

## Run defaults for PR previews

```
docker run -d --name <container> <labels> \
  -p 127.0.0.1::<container-port> \
  --cap-drop ALL --security-opt no-new-privileges:true \
  --memory 512m --cpus 1 --restart no \
  <image>:pr-<N>-<short>
```

- `-p 127.0.0.1::<port>` publishes on a free host port, loopback only. Read it with `docker port <container> <port>/tcp` (take the first line).
- Readiness: poll `http://127.0.0.1:<host-port><health-path>` every 2 s for up to 60 s with `curl -fsS --max-time 5`; the container must still be `running`.
- Runtime secrets, if the user supplies any, go in via `--env-file <path outside the repo>`. Never `-e SECRET=...`, never `ARG`/`ENV` in the image.

## Hard stops

`docker` and `release` never do these. If a request requires one, stop and report what the user can do instead.

1. Use a remote or non-local daemon. Before any other command: `DOCKER_HOST` must be unset or a local socket, and `docker context inspect --format '{{.Endpoints.docker.Host}}'` must start with `unix://` or `npipe://`.
2. Start Docker Desktop or change the Docker context or daemon configuration. If the daemon is not reachable, report it.
3. Remove, stop, kill or overwrite anything that does not carry the `<label-ns>.managed-by` label, unless the user names the exact container, image, network or volume in the current chat.
4. Run `docker system prune`, `docker image prune -a`, `docker volume prune`, `docker builder prune`, `docker compose down -v`, `docker volume rm` or `docker rm -v` unless the user explicitly asked for that command in the current chat. List what it would affect first (`docker ps -a`, `docker images`, `docker volume ls`, `docker system df`). Never remove a volume unless the user names it.
5. Use `--privileged`, `--network host`, `--pid host`, `--cap-add`, `--device`, `--security-opt seccomp=unconfined`, or mount `/var/run/docker.sock`, `/` or the home directory.
6. Publish a port on `0.0.0.0` or without an explicit `127.0.0.1` binding.
7. Put secrets in image layers, build args, labels, command lines or output. Redact `Env` values when reporting; select fields with `docker inspect --format` instead of dumping the whole document.
8. Run a build or container from a fork PR (`isCrossRepository: true`) without the user's explicit confirmation in the current chat: a Dockerfile executes arbitrary code.
9. Push images to a registry or run `docker login`. Pull only images the user names or the repository's Dockerfile and compose files reference.
10. Run interactive sessions (`docker run -it`, `docker exec -it`, `docker attach`) or follow logs without a bound (`docker logs -f`); use `--tail` and `--since`.
