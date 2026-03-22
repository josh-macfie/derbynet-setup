#!/bin/bash
# start-race.sh — start DerbyNet, attach USB timer, launch derby-timer.jar
# Usage: ./start-race.sh [busid]   e.g. ./start-race.sh 1-3
# Returns the terminal immediately. Use stop-race.sh to shut down cleanly.

TIMER_JAR="$HOME/derby/derby-timer.jar"
TIMER_PORT="/dev/ttyUSB0"
BUSID="${1:-}"
PID_FILE="$HOME/derby/derby-timer.pid"
LOG_FILE="$HOME/derby/timer-$(date +%Y%m%d-%H%M).log"

# ── Guard: already running? ──────────────────────────────────────────────────
if [ -f "$PID_FILE" ] && kill -0 "$(cat "$PID_FILE")" 2>/dev/null; then
    echo "derby-timer.jar is already running (PID $(cat "$PID_FILE"))."
    echo "Run stop-race.sh first, or check: tail -f $LOG_FILE"
    exit 1
fi

# ── 1. Start DerbyNet container ──────────────────────────────────────────────
echo "[1/3] Starting DerbyNet..."
if curl -sf -o /dev/null http://localhost/setup.php 2>/dev/null; then
    echo "  Already running at http://localhost"
else
    docker start derbynet
    echo -n "  Waiting for DerbyNet"
    for i in $(seq 1 15); do
        sleep 1
        if curl -sf -o /dev/null http://localhost/setup.php 2>/dev/null; then
            echo " OK"
            break
        fi
        echo -n "."
        if [ "$i" -eq 15 ]; then
            echo " TIMEOUT — check: docker logs derbynet"
            exit 1
        fi
    done
fi
echo "  DerbyNet: http://localhost"

# ── 2. Attach USB device via usbipd-win ─────────────────────────────────────
echo "[2/3] Attaching USB timer via usbipd-win..."
if [ -z "$BUSID" ]; then
    BUSID=$(powershell.exe -Command "usbipd list" 2>/dev/null \
        | grep -i "PL2303\|Prolific" \
        | awk '{print $1}' | head -1 | tr -d '\r')
    if [ -z "$BUSID" ]; then
        echo "  ERROR: Could not auto-detect PL2303 BusID."
        echo "  Run from Windows: usbipd list"
        echo "  Then pass BusID: $0 1-3"
        exit 1
    fi
fi
echo "  BusID: $BUSID"

powershell.exe -Command "Start-Process powershell -ArgumentList '-NoProfile -Command usbipd attach --wsl --auto-attach --busid $BUSID' -WindowStyle Hidden" 2>/dev/null

echo -n "  Waiting for $TIMER_PORT"
for i in $(seq 1 10); do
    sleep 1
    if [ -e "$TIMER_PORT" ]; then
        echo " OK"
        break
    fi
    echo -n "."
    if [ "$i" -eq 10 ]; then
        echo " TIMEOUT"
        echo "  Is the adapter plugged in? Check: powershell.exe -Command 'usbipd list'"
        exit 1
    fi
done

# ── 3. Launch derby-timer.jar in background ──────────────────────────────────
echo "[3/3] Starting derby-timer.jar (background)..."
nohup java -jar "$TIMER_JAR" -x -n "$TIMER_PORT" -d FastTrack http://localhost \
    > "$LOG_FILE" 2>&1 &
echo $! > "$PID_FILE"

echo -n "  Waiting for timer connection"
for i in $(seq 1 15); do
    sleep 1
    if ! kill -0 "$(cat "$PID_FILE")" 2>/dev/null; then
        echo " FAILED"
        echo "  ERROR: derby-timer.jar crashed. Log:"
        tail -20 "$LOG_FILE"
        rm -f "$PID_FILE"
        exit 1
    fi
    if grep -q "Successful login" "$LOG_FILE" 2>/dev/null; then
        echo " OK"
        break
    fi
    if grep -q "Login failed\|login failed" "$LOG_FILE" 2>/dev/null; then
        echo " FAILED"
        echo "  ERROR: DerbyNet login rejected. Has setup been completed at http://localhost/setup.php?"
        tail -10 "$LOG_FILE"
        kill "$(cat "$PID_FILE")" 2>/dev/null
        rm -f "$PID_FILE"
        exit 1
    fi
    echo -n "."
    if [ "$i" -eq 15 ]; then
        echo " TIMEOUT — check log: tail -f $LOG_FILE"
    fi
done

if grep -q "Identified as" "$LOG_FILE" 2>/dev/null; then
    TIMER_ID=$(grep "Identified as" "$LOG_FILE" | tail -1)
    echo "  $TIMER_ID"
fi

echo "  PID: $(cat "$PID_FILE")"
echo "  Log: $LOG_FILE"
echo ""
echo "  Stack is running. Open http://localhost in your browser."
echo "  Monitor timer: tail -f $LOG_FILE"
echo "  Stop everything: ~/derby/stop-race.sh"
