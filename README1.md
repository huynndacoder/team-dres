# DRES Hosting Guide

How to build, run, and publicly expose the DRES evaluation server.

---

## Prerequisites

| What | Required? | Install |
|------|-----------|---------|
| Docker | Recommended | https://docs.docker.com/get-docker/ |
| Java 17+ | Only if NOT using Docker | `apt install openjdk-17-jdk` |
| ngrok | For public URL | https://ngrok.com/download |

---

## Option A: Docker (recommended)

No local Java or Gradle needed. Single build, works everywhere.

### Build
```bash
docker build -t dres .
```

### Run (detached — for ngrok / background)
```bash
docker run -d -p 8080:8080 --name dres dres
```

### Run (interactive — CLI prompt available)
```bash
docker run -it -p 8080:8080 --name dres dres
```
The entrypoint auto-detects TTY: detached wraps in a pseudo-terminal so the server stays alive, interactive gives you the admin CLI directly.

### Stop / restart
```bash
docker rm -f dres        # kill
docker start dres        # restart an existing container
```

---

## Option B: Native Gradle

Use if you have Java 17 locally and want faster rebuilds.

### Build & run (one command)
```bash
./start.sh
```

Or step by step:
```bash
# Build
./gradlew distTar
mkdir -p dist && tar xf backend/build/distributions/dres-dist.tar -C dist
chmod +x dist/dres-dist/lib/ffmpeg/ffmpeg dist/dres-dist/lib/ffmpeg/ffprobe

# Run
rm -f data/xd.lck
script -q -c "dist/dres-dist/bin/backend config.json" logs/dres.log
```

> **Why `script`?** DRES runs a built-in CLI loop using JLine3. Without a TTY, JLine hits EOF on stdin, the CLI exits, and the **entire server shuts down**. The `script` command provides a pseudo-terminal that keeps DRES alive when running in the background.

---

## Exposing with ngrok

```bash
# Start tunnel (free tier — random URL each restart)
ngrok http 8080

# Get the public URL
curl -s http://127.0.0.1:4040/api/tunnels | \
  python3 -c "import sys,json; print(json.load(sys.stdin)['tunnels'][0]['public_url'])"
```

**For a stable URL:** sign up at ngrok.com, get your auth token, then:
```bash
ngrok config add-authtoken <token>
ngrok http 8080 --domain=your-reserved-domain.ngrok-free.app
```

---

## First steps after hosting

### 1. Create an admin user

**Docker (detached):** attach to the running container CLI:
```bash
docker attach dres
DRES> user create -u admin -p password -r ADMIN
```
Press `Ctrl+P Ctrl+Q` to detach without stopping.

**Native:** find the DRES PTY and send the command:
```bash
ps aux | grep "dev.dres.DRES" | grep -v grep
# note the pts/X in the TTY column, then:
echo "user create -u admin -p password -r ADMIN" > /dev/pts/X
```

### 2. Open the Web UI

Navigate to your ngrok URL in a browser and log in with the admin credentials. From there you can:
- Create evaluation templates
- Set up media collections
- Manage users and teams
- Start evaluation runs

### 3. Create additional users

```
DRES> user create -u participant1 -p pass123 -r PARTICIPANT
DRES> user create -u viewer1      -p pass123 -r VIEWER
```

### 4. Participant systems

Participants interact via the REST API (OpenAPI spec at `/clientapi.json`). See the [client examples repo](https://github.com/dres-dev/Client-Examples).

---

## CLI quick reference

| Command | Description |
|---------|-------------|
| `help` | List all commands |
| `user create -u <name> -p <pass> -r <role>` | Create user (ADMIN, PARTICIPANT, VIEWER) |
| `collection create -n <name> -d <desc> -p <path>` | Create media collection |
| `collection scan -c <name> -vt mp4` | Import video files from collection path |
| `collection scan -c <name> -it png` | Import images |
| `config` | Show current config |
| `quit` / `exit` | Stop server |

---

## Troubleshooting

| Symptom | Likely cause | Fix |
|---------|-------------|-----|
| `Address already in use` on port 8080 | Previous DRES still running | `pkill -f "dev.dres.DRES"` or `docker rm -f dres` |
| `UnsupportedClassVersionError` / `class file version 61.0` | Java 11 used instead of 17 | Set `JAVA_HOME` to Java 17; or use Docker |
| `xd.lck` / database lock error | Unclean shutdown left stale lock | `rm -f data/xd.lck` (Docker entrypoint does this automatically) |
| FFmpeg "does not exist or is not executable" | Missing executable permission | `chmod +x dist/dres-dist/lib/ffmpeg/ffmpeg dist/dres-dist/lib/ffmpeg/ffprobe` |
| Server starts then immediately stops | No TTY provided to JLine | Use `script -c` wrapper or `docker run -it` |
| `kaptGenerateStubsKotlin` JVM target mismatch | Gradle build without the fix | Use Docker build (avoids this); for native, the fix is committed |
| ngrok URL changes every restart | Free tier random subdomain | Sign up for ngrok and use a reserved domain |

---

## Files you should commit

| File | Why |
|------|-----|
| `Dockerfile` | Fixed: JDK 17, FFmpeg perms, TTY auto-detect, stale lock cleanup |
| `backend/build.gradle` | Fixed: JVM target 17 applied to all KotlinCompile tasks including kapt |
| `start.sh` | Portable startup script for native (non-Docker) runs |
| `README1.md` | This file |
