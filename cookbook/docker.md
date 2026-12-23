# Docker

[All pages](README.md)

## Look

### Containers, including the dead ones

🟩 **Read-only check** · Docker host · bash

```bash
docker ps -a
```

### Why did it stop

🟩 **Read-only check** · Docker host · bash

```bash
docker logs --tail 100 my-app
docker inspect my-app --format '{{.State.ExitCode}} OOM={{.State.OOMKilled}} {{.State.Error}}'
```

> 137 is killed, often out of memory. 143 is a normal stop. 127 is command not found. 1 is the app's own error: read the log.

### Live CPU and memory

🟩 **Read-only check** · Docker host · bash

```bash
docker stats --no-stream
```

### Its IP address and mounts

🟩 **Read-only check** · Docker host · bash

```bash
docker inspect my-app --format '{{range .NetworkSettings.Networks}}{{.IPAddress}} {{end}}'
docker inspect my-app --format '{{json .Mounts}}'
```

## Run

### Start a container that survives reboots

🟧 **Change** · Docker host · bash

```bash
docker run -d --name my-app --restart unless-stopped -p 8080:80 nginx:stable
```

> This port is open to your whole network, and Docker bypasses `ufw`. For this machine only, use `-p 127.0.0.1:8080:80`.

### Get a shell inside

🟧 **Change** · Docker host · bash

```bash
docker exec -it my-app sh
```

### Copy files in or out

🟧 **Change** · Docker host · bash

```bash
docker cp my-app:/etc/nginx/nginx.conf ./nginx.conf
```

### Remove it

🟥 **Rollback** · Docker host · bash

```bash
docker rm -f my-app
```

> Anything written inside the container and not on a volume is gone.

## Build

### Build, tag and push

🟧 **Change** · Docker host · bash

```bash
docker build -t registry.example.com/my-app:1.0.0 .
docker push registry.example.com/my-app:1.0.0
```

### Log in to Amazon ECR

🟧 **Change** · Docker host · bash

```bash
aws ecr get-login-password --region us-east-1 | docker login --username AWS --password-stdin 111122223333.dkr.ecr.us-east-1.amazonaws.com
```

## Compose

### Start and follow a stack

🟧 **Change** · Docker host · bash

```bash
docker compose up -d
docker compose logs -f --tail 50
```

### Stop it and remove its containers

🟥 **Rollback** · Docker host · bash

```bash
docker compose down
```

> `docker compose down -v` also deletes the volumes, **and the data in them**.

## Clean up

### What's using the space

🟩 **Read-only check** · Docker host · bash

```bash
docker system df
```

### Remove stopped containers and dangling images

🟧 **Change** · Docker host · bash

```bash
docker system prune
```

> Adding `-a` removes every image not in use. Adding `--volumes` deletes data.

---

_Status: draft, 2026-12-22. Options accepted by Docker 29. Not run against containers._
