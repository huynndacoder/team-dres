#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
CONFIG="${1:-$SCRIPT_DIR/config.json}"
DIST_DIR="$SCRIPT_DIR/dist/dres-dist"
BACKEND_BIN="$DIST_DIR/bin/backend"
DATA_DIR="$SCRIPT_DIR/data"
LOG_DIR="$SCRIPT_DIR/logs"

find_java() {
    if [ -n "$JAVA_HOME" ] && [ -x "$JAVA_HOME/bin/java" ]; then
        echo "$JAVA_HOME/bin/java"
        return
    fi
    for d in /usr/lib/jvm/java-17-openjdk /usr/lib/jvm/java-21-openjdk; do
        if [ -x "$d/bin/java" ]; then
            echo "$d/bin/java"
            return
        fi
    done
    if command -v java >/dev/null 2>&1; then
        ver=$(java -version 2>&1 | head -1)
        if echo "$ver" | grep -qE 'version "(1[7-9]|[2-9][0-9])'; then
            echo "$(command -v java)"
            return
        fi
    fi
    echo ""
}

JAVA_BIN=$(find_java)
if [ -z "$JAVA_BIN" ]; then
    echo "ERROR: Java 17+ not found. Install OpenJDK 17 or set JAVA_HOME." >&2
    exit 1
fi
export JAVA_HOME="$(dirname "$(dirname "$JAVA_BIN")")"
echo "Java: $JAVA_BIN"

cd "$SCRIPT_DIR"

if [ ! -x "$BACKEND_BIN" ]; then
    echo "Building distribution..."
    ./gradlew distTar --no-daemon
    mkdir -p dist
    tar xf backend/build/distributions/dres-dist.tar -C dist
    chmod +x "$DIST_DIR/lib/ffmpeg/ffmpeg" "$DIST_DIR/lib/ffmpeg/ffprobe"
    echo "Build done."
fi

pkill -f "dev.dres.DRES" 2>/dev/null || true
rm -f "$DATA_DIR/xd.lck"
mkdir -p "$LOG_DIR"

echo "Starting DRES on port $(grep -oP '"httpPort"\s*:\s*\K[0-9]+' "$CONFIG" || echo 8080)..."
echo "Log: $LOG_DIR/dres.log"

exec script -q -c "$BACKEND_BIN $CONFIG" "$LOG_DIR/dres.log"
