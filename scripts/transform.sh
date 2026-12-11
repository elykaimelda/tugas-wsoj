#!/bin/bash

BASE_DIR="/opt/pipeline_cuaca"
TANGGAL=$(date +%Y-%m-%d)
WAKTU=$(date +%H%M%S)

RAW_DIR="$BASE_DIR/data/raw/$TANGGAL"
CLEAN_DIR="$BASE_DIR/data/clean/$TANGGAL"
ARCHIVE_DIR="$BASE_DIR/archive"
LOG_FILE="$BASE_DIR/logs/pipeline.log"

mkdir -p "$CLEAN_DIR" "$ARCHIVE_DIR"

echo "[$TANGGAL $WAKTU] [STAGE 2] Memulai Data Cleaning & Transformation..." | tee -a "$LOG_FILE"

# Ambil file JSON mentah terbaru hari ini
LATEST_JSON=$(ls -t "$RAW_DIR"/cuaca_raw_*.json 2>/dev/null | head -n 1)

if [ -z "$LATEST_JSON" ]; then
    echo "[$TANGGAL $WAKTU] [ERROR] File JSON mentah tidak ditemukan di $RAW_DIR" | tee -a "$LOG_FILE"
    exit 1
fi

CSV_TEMP="$CLEAN_DIR/temp.csv"
CSV_FINAL="$CLEAN_DIR/cuaca_clean_$TANGGAL.csv"
CSV_LATEST="$BASE_DIR/data/clean/cuaca_terbaru.csv"
SUMMARY_TXT="$CLEAN_DIR/ringkasan_$TANGGAL.txt"

# 1. Ekstrak JSON ke CSV menggunakan jq, bersihkan tanda kutip dengan sed, hapus duplikat dengan sort & uniq
jq -r '.data[0].cuaca[][] | [.local_datetime, .t, .hu, .weather_desc, .ws] | @csv' "$LATEST_JSON" \
    | sed 's/"//g' | sort | uniq > "$CSV_TEMP"

# Tambahkan Header CSV
echo "Waktu_Lokal,Suhu_C,Kelembapan_Persen,Kondisi_Cuaca,Kecepatan_Angin_kmj" > "$CSV_FINAL"
cat "$CSV_TEMP" >> "$CSV_FINAL"
rm -f "$CSV_TEMP"

# Salin sebagai file terbaru
cp "$CSV_FINAL" "$CSV_LATEST"

# 2. Buat Ringkasan Statistik Sederhana menggunakan awk, grep, sort, uniq
TOTAL_BARIS=$(tail -n +2 "$CSV_FINAL" | wc -l)
RATA_SUHU=$(tail -n +2 "$CSV_FINAL" | awk -F',' '{sum+=$2; count++} END {if(count>0) printf "%.2f", sum/count; else print 0}')
SUHU_MAX=$(tail -n +2 "$CSV_FINAL" | awk -F',' 'BEGIN{max=0} {if($2>max) max=$2} END {print max}')
CUACA_DOMINAN=$(tail -n +2 "$CSV_FINAL" | awk -F',' '{print $4}' | sort | uniq -c | sort -nr | head -n 1 | awk '{$1=""; print $0}' | sed 's/^ //')

# Hitung Top Visitor IP dari access log terbaru
LATEST_WEBLOG=$(ls -t "$RAW_DIR"/apache_access_*.log 2>/dev/null | head -n 1)
if [ -n "$LATEST_WEBLOG" ]; then
    TOP_IP=$(awk '{print $1}' "$LATEST_WEBLOG" | grep -E '^[0-9]+\.' | sort | uniq -c | sort -nr | head -n 1 | awk '{print $2 " (" $1 " hits)"}')
else
    TOP_IP="Tidak tersedia"
fi

cat <<EOF> "$SUMMARY_TXT"
Wilayah           : Keputih, Sukolilo, Surabaya (35.78.09.1001)
Waktu Pembaruan   : $TANGGAL $WAKTU WIB
Total Prediksi    : $TOTAL_BARIS titik waktu
Rata-rata Suhu    : $RATA_SUHU °C
Suhu Maksimum     : $SUHU_MAX °C
Cuaca Dominan     : $CUACA_DOMINAN
Top Visitor IP    : $TOP_IP
EOF

echo "[$TANGGAL $WAKTU] [OK] Data bersih tersimpan di $CSV_FINAL" | tee -a "$LOG_FILE"

# 3. Arsipkan data mentah lama (> 7 hari) menggunakan tar & gzip
find "$BASE_DIR/data/raw" -mindepth 1 -maxdepth 1 -type d -mtime +7 | while read -r OLD_DIR; do
    DIR_NAME=$(basename "$OLD_DIR")
    tar -czf "$ARCHIVE_DIR/raw_$DIR_NAME.tar.gz" -C "$BASE_DIR/data/raw" "$DIR_NAME" && rm -rf "$OLD_DIR"
    echo "[$TANGGAL $WAKTU] [ARCHIVE] Mengarsipkan $DIR_NAME ke archive/raw_$DIR_NAME.tar.gz" | tee -a "$LOG_FILE"
done
