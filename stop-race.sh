#!/bin/bash
# stop-race.sh — cleanly shut down derby-timer.jar and DerbyNet

PID_FILE="$HOME/derby/derby-timer.pid"

# ── 1. Stop derby-timer.jar ──────────────────────────────────────────────────
echo "[1/2] Stopping derby-timer.jar..."
if [ -f "$PID_FILE" ]; then
    PID=$(cat "$PID_FILE")
    if kill -0 "$PID" 2>/dev/null; then
        kill "$PID"
        sleep 1
        echo "  Stopped (PID $PID)"
    else
        echo "  Already stopped"
    fi
    rm -f "$PID_FILE"
else
    # PID file missing — try by name
    if pkill -f derby-timer.jar 2>/dev/null; then
        echo "  Stopped (found by name)"
    else
        echo "  Not running"
    fi
fi

# ── 2. Stop DerbyNet ─────────────────────────────────────────────────────────
echo "[2/2] Stopping DerbyNet..."
if docker ps --format '{{.Names}}' | grep -q '^derbynet$'; then
    docker stop derbynet
    echo "  Stopped"
else
    echo "  Not running"
fi

echo ""
echo "Done. Race data is safe in ~/derbynet-data/"
echo ""
echo "Timer logs in ~/derby/:"
ls -lh ~/derby/timer-*.log 2>/dev/null | awk '{print "  " $NF, $5}' || echo "  (none)"
