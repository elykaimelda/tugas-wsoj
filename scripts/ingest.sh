#!/bin/bash

BASE_DIR="/opt/pipeline_cuaca"
TANGGAL=$(date +%Y-%m-%d)
WAKTU=$(date +%H%M%S)

RAW_DIR="$BASE_DIR/data/raw/$TANGGAL"
LOG_FILE="$BASE_DIR/logs/pipeline.log"

# Wilayah: Keputih, Sukolilo, Surabaya (35.78.09.1001)
API_URL="https://api.bmkg.go.id/publik/prakiraan-cuaca?adm4=35.78.09.1001"
WEB_LOG="/var/log/apache2/access.log"

mkdir -p "$RAW_DIR" "$BASE_DIR/logs"

echo "[$TANGGAL $WAKTU] [STAGE 1] Memulai Data Ingestion..." | tee -a "$LOG_FILE"

# 1. Cek Konektivitas Jaringan (ping / nc)
if ping -c 1 -W 3 api.bmkg.go.id > /dev/null 2>&1 || nc -zw 3 api.bmkg.go.id 443 > /dev/null 2>&1; then
    echo "[$TANGGAL $WAKTU] [OK] Koneksi ke api.bmkg.go.id berhasil." | tee -a "$LOG_FILE"
else
    echo "[$TANGGAL $WAKTU] [ERROR] Koneksi ke api.bmkg.go.id gagal!" | tee -a "$LOG_FILE"
    exit 1
fi

# 2. Tarik Data Mentah API Cuaca BMKG menggunakan curl
RAW_JSON="$RAW_DIR/cuaca_raw_$WAKTU.json"
HTTP_CODE=$(curl -s -w "%{http_code}" -o "$RAW_JSON" "$API_URL")

if [ "$HTTP_CODE" -eq 200 ] && [ -s "$RAW_JSON" ]; then
    echo "[$TANGGAL $WAKTU] [OK] Data cuaca tersimpan di $RAW_JSON" | tee -a "$LOG_FILE"
else
    echo "[$TANGGAL $WAKTU] [ERROR] Gagal mengunduh data API (HTTP $HTTP_CODE)." | tee -a "$LOG_FILE"
    rm -f "$RAW_JSON"
    exit 1
fi

# 3. Ambil Access Log Web Server Lokal (Apache2)
RAW_WEBLOG="$RAW_DIR/apache_access_$WAKTU.log"
if [ -r "$WEB_LOG" ]; then
    tail -n 100 "$WEB_LOG" > "$RAW_WEBLOG"
    echo "[$TANGGAL $WAKTU] [OK] Access log disalin ke $RAW_WEBLOG" | tee -a "$LOG_FILE"
else
    echo "[$TANGGAL $WAKTU] [WARN] Tidak memiliki izin baca untuk $WEB_LOG" | tee -a "$LOG_FILE"
fi

