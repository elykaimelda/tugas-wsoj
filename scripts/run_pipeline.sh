#!/bin/bash

BASE_DIR="/opt/pipeline_cuaca"
LOG_FILE="$BASE_DIR/logs/pipeline.log"

echo "==================================================" >> "$LOG_FILE"
echo "Eksekusi Pipeline dimulai pada: $(date)" >> "$LOG_FILE"

# Jalankan Tahap 1, 2, dan 3 secara berurutan
"$BASE_DIR/scripts/ingest.sh" && \
"$BASE_DIR/scripts/transform.sh" && \
"$BASE_DIR/scripts/serve.sh"

# Catat penggunaan resource sistem (ps)
echo "--- Resource Usage Snapshot ---" >> "$LOG_FILE"
ps -eo pid,user,%cpu,%mem,comm --sort=-%mem | head -n 6 >> "$LOG_FILE"
echo "Eksekusi Pipeline selesai pada: $(date)" >> "$LOG_FILE"
