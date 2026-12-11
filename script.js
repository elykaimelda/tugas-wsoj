document.addEventListener("DOMContentLoaded", () => {
    generateRaindrops(75);
    loadWeatherCSV();
});

// Membuat 75 partikel rintik hujan untuk animasi latar
function generateRaindrops(count) {
    const rainContainer = document.getElementById("anim-rain");
    if (!rainContainer) return;

    for (let i = 0; i < count; i++) {
        const drop = document.createElement("div");
        drop.classList.add("raindrop");
        drop.style.left = `${Math.random() * 100}%`;
        drop.style.animationDuration = `${0.55 + Math.random() * 0.65}s`;
        drop.style.animationDelay = `${Math.random() * 2}s`;
        drop.style.opacity = `${0.4 + Math.random() * 0.6}`;
        rainContainer.appendChild(drop);
    }
}

// Mengecek apakah waktu prakiraan masuk rentang malam (18.00 - 04.59)
function isNightTime(waktuStr) {
    // Format waktuStr: "2026-12-10 22:00:00"
    const parts = waktuStr.trim().split(" ");
    if (parts.length < 2) return false;

    const hour = parseInt(parts[1].split(":")[0], 10);
    if (isNaN(hour)) return false;

    // Pukul 18.00 sampai 04.00 (18..23 atau 0..4) dianggap malam
    return hour >= 18 || hour <= 4;
}

// Menentukan tema visual dan ikon berdasarkan waktu (siang/malam) & kondisi cuaca
function getWeatherVisuals(conditionText, waktuStr) {
    const desc = conditionText.toLowerCase();
    const night = isNightTime(waktuStr);

    // 1. Jika Hujan / Petir / Gerimis
    if (desc.includes("hujan") || desc.includes("petir") || desc.includes("gerimis")) {
        return {
            theme: "theme-rainy",
            icon: desc.includes("petir") ? "⛈️" : "🌧️",
            periodLabel: night ? "Malam Hari" : "Siang Hari"
        };
    }

    // 2. Jika Waktu Malam (18.00 - 04.00) -> Gunakan Bulan Sabit saja
    if (night) {
        return {
            theme: "theme-night",
            icon: "🌙",
            periodLabel: "Malam Hari"
        };
    }

    // 3. Jika Siang & Berawan / Mendung / Kabut
    if (desc.includes("berawan") || desc.includes("mendung") || desc.includes("kabut") || desc.includes("asap")) {
        return {
            theme: "theme-cloudy",
            icon: desc.includes("cerah berawan") ? "⛅" : "☁️",
            periodLabel: "Siang Hari"
        };
    }

    // 4. Default Siang Cerah -> Matahari
    return {
        theme: "theme-sunny",
        icon: "☀️",
        periodLabel: "Siang Hari"
    };
}

// Menerapkan tema ke <body> dan memperbarui Hero Card
function updateHeroDisplay(row, avgTemp, maxTemp) {
    const visuals = getWeatherVisuals(row.kondisi, row.waktu);

    // Ganti class tema di body (memicu matahari / bulan sabit / awan / hujan)
    document.body.classList.remove("theme-sunny", "theme-night", "theme-cloudy", "theme-rainy");
    document.body.classList.add(visuals.theme);

    document.getElementById("hero-icon").textContent = visuals.icon;
    document.getElementById("current-temp").textContent = row.suhu;
    document.getElementById("current-condition").textContent = row.kondisi;
    document.getElementById("current-time").textContent = `Waktu Prakiraan: ${row.waktu} WIB (${visuals.periodLabel})`;
    document.getElementById("current-humidity").textContent = `${row.kelembapan}%`;
    document.getElementById("current-wind").textContent = `${row.angin} km/j`;
    document.getElementById("avg-temp").textContent = `${avgTemp} °C`;
    document.getElementById("max-temp").textContent = `${maxTemp} °C`;
}

// Membaca file cuaca_terbaru.csv hasil ekspor pipeline di /var/www/pawsoj
async function loadWeatherCSV() {
    try {
        const response = await fetch(`cuaca_terbaru.csv?t=${Date.now()}`);
        if (!response.ok) throw new Error("Gagal memuat cuaca_terbaru.csv");

        const csvText = await response.text();
        const lines = csvText.trim().split("\n");

        if (lines.length <= 1) throw new Error("Dataset CSV kosong");

        const records = [];
        for (let i = 1; i < lines.length; i++) {
            const cols = lines[i].split(",");
            if (cols.length >= 5) {
                records.push({
                    waktu: cols[0].trim(),
                    suhu: parseFloat(cols[1].trim()),
                    kelembapan: cols[2].trim(),
                    kondisi: cols[3].trim(),
                    angin: cols[4].trim()
                });
            }
        }

        const temps = records.map(r => r.suhu).filter(n => !isNaN(n));
        const avgTemp = (temps.reduce((a, b) => a + b, 0) / temps.length).toFixed(1);
        const maxTemp = Math.max(...temps).toFixed(1);

        document.getElementById("last-updated").textContent =
            `Diperbarui otomatis dari cuaca_terbaru.csv • Total ${records.length} titik prakiraan`;
        document.getElementById("record-count").textContent = `${records.length} Baris Data`;

        // Cari indeks data yang waktunya paling dekat dengan jam saat ini
        const now = new Date();
        let currentIndex = 0;
        let minDiff = Infinity;

        records.forEach((row, idx) => {
            const rowDate = new Date(row.waktu.replace(" ", "T"));
            if (!isNaN(rowDate)) {
                const diff = Math.abs(now - rowDate);
                if (diff < minDiff) {
                    minDiff = diff;
                    currentIndex = idx;
                }
            }
        });

        // Tampilkan data yang paling sesuai dengan waktu sekarang
        updateHeroDisplay(records[currentIndex], avgTemp, maxTemp);

        // Render kartu prakiraan per 3 jam
        const hourlyContainer = document.getElementById("hourly-list");
        hourlyContainer.innerHTML = "";

        records.forEach((row, index) => {
            const visuals = getWeatherVisuals(row.kondisi, row.waktu);
            const shortTime = row.waktu.split(" ")[1] ? row.waktu.split(" ")[1].slice(0, 5) : row.waktu;
            const shortDate = row.waktu.split(" ")[0] ? row.waktu.split(" ")[0].slice(5) : "";

            const card = document.createElement("div");
            card.className = `hour-card ${index === currentIndex ? "active" : ""}`;
            card.innerHTML = `
                <div class="hour-time">${shortDate} • ${shortTime}</div>
                <div class="hour-icon">${visuals.icon}</div>
                <div class="hour-temp">${row.suhu}°C</div>
                <div class="hour-desc">${row.kondisi}</div>
            `;

            card.addEventListener("click", () => {
                document.querySelectorAll(".hour-card").forEach(c => c.classList.remove("active"));
                card.classList.add("active");
                updateHeroDisplay(row, avgTemp, maxTemp);
            });

            hourlyContainer.appendChild(card);
        });

        // Render tabel lengkap dataset CSV
        const tableBody = document.getElementById("weather-table-body");
        tableBody.innerHTML = "";

        records.forEach(row => {
            const visuals = getWeatherVisuals(row.kondisi, row.waktu);
            const tr = document.createElement("tr");
            tr.innerHTML = `
                <td>${row.waktu}</td>
                <td><strong>${row.suhu} °C</strong></td>
                <td>${row.kelembapan}%</td>
                <td>${visuals.icon} ${row.kondisi}</td>
                <td>${row.angin} km/j</td>
            `;
            tableBody.appendChild(tr);
        });

    } catch (error) {
        console.error(error);
        document.getElementById("last-updated").textContent =
            "Gagal membaca cuaca_terbaru.csv. Pastikan pipeline sudah dijalankan.";
    }
}
