#!/bin/bash

BASE_DIR="/opt/pipeline_cuaca"
TANGGAL=$(date +%Y-%m-%d)
WAKTU=$(date +%H:%M:%S)
WEB_DIR="/var/www/pawsoj"
LOG_FILE="$BASE_DIR/logs/pipeline.log"

CSV_HARIAN="$BASE_DIR/data/clean/$TANGGAL/cuaca_clean_$TANGGAL.csv"
CSV_LATEST="$BASE_DIR/data/clean/cuaca_terbaru.csv"

mkdir -p "$WEB_DIR"

echo "[$TANGGAL $WAKTU] [STAGE 3] Menyalin file CSV bersih ke $WEB_DIR..." | tee -a "$LOG_FILE"

if [ -f "$CSV_HARIAN" ]; then
    cp "$CSV_HARIAN" "$WEB_DIR/cuaca_clean_$TANGGAL.csv"
    echo "[$TANGGAL $WAKTU] [OK] Disalin: cuaca_clean_$TANGGAL.csv" | tee -a "$LOG_FILE"
fi

if [ -f "$CSV_LATEST" ]; then
    cp "$CSV_LATEST" "$WEB_DIR/cuaca_terbaru.csv"
    echo "[$TANGGAL $WAKTU] [OK] Disalin: cuaca_terbaru.csv" | tee -a "$LOG_FILE"
else
    echo "[$TANGGAL $WAKTU] [ERROR] File $CSV_LATEST tidak ditemukan!" | tee -a "$LOG_FILE"
    exit 1
fi
# Auto-deploy verified via Git Hook
