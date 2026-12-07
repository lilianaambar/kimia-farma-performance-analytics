# 💊 Performance Analytics Kimia Farma 2020–2023

> Evaluasi kinerja bisnis Kimia Farma selama 4 tahun (2020–2023) menggunakan **Google BigQuery** untuk pengolahan data dan **Google Looker Studio** untuk dashboard interaktif.
>
> *Project-Based Internship: Big Data Analytics — Kimia Farma × Rakamin Academy*

| 📊 Dashboard | 🎥 Video Presentasi | 📑 Slide |
|---|---|---|
| [Looker Studio](https://datastudio.google.com/reporting/806cbd52-d10a-49ff-b712-970f489c4ddf) | [YouTube](https://youtu.be/Bsc-q84A8OQ) | [Google Slides](https://canva.link/7l215sbxbgp2ss4) |

---

## 📌 Daftar Isi
1. [Latar Belakang](#-latar-belakang)
2. [Dataset](#-dataset)
3. [Tools](#-tools)
4. [Alur Kerja](#-alur-kerja)
5. [Data Quality Check](#-data-quality-check)
6. [Tabel Analisa & Logika Bisnis](#-tabel-analisa--logika-bisnis)
7. [Ringkasan Hasil, Insight & Rekomendasi](#-ringkasan-hasil-insight--rekomendasi)
8. [Dashboard](#-dashboard)
9. [Struktur Repository](#-struktur-repository)
10. [Cara Menjalankan Ulang](#-cara-menjalankan-ulang)

---

## 🎯 Latar Belakang

Kimia Farma, perusahaan farmasi BUMN pertama di Indonesia, memiliki ribuan cabang (apotek, klinik, dan laboratorium) di seluruh Indonesia. Proyek ini bertujuan untuk:

- Membangun **tabel analisa terintegrasi** dari data transaksi, cabang, dan produk.
- Menghitung metrik bisnis utama: **nett sales**, **persentase laba**, dan **nett profit**.
- Menyajikan **dashboard performa** 2020–2023 sebagai dasar rekomendasi strategi bisnis.

---

## 🗂️ Dataset

| Tabel | Baris | Deskripsi | Kunci |
|---|---:|---|---|
| `kf_final_transaction` | 672.458 | Data transaksi penjualan 2020–2023 | `transaction_id` |
| `kf_kantor_cabang` | 1.725 | Data cabang: kategori, kota, provinsi, rating | `branch_id` |
| `kf_product` | 150 | Data produk obat: nama, kategori, harga | `product_id` |
| `kf_inventory` | 1.035.000 | Data stok (opname) per cabang & produk | `Inventory_ID` |

<details>
<summary><b>Data dictionary lengkap</b></summary>

**kf_final_transaction** — `transaction_id`, `date`, `branch_id`, `customer_name`, `product_id`, `price`, `discount_percentage`, `rating`

**kf_kantor_cabang** — `branch_id`, `branch_category`, `branch_name`, `kota`, `provinsi`, `rating`

**kf_product** — `product_id`, `product_name`, `product_category`, `price`

**kf_inventory** — `Inventory_ID`, `branch_id`, `product_id`, `product_name`, `opname_stock`

</details>

---

## 🛠️ Tools

| Tool | Kegunaan |
|---|---|
| **Google BigQuery** | Penyimpanan data, data quality check, pembuatan tabel analisa (SQL) |
| **Google Looker Studio** | Dashboard interaktif |
| **GitHub** | Dokumentasi & version control query SQL |

---

## 🔄 Alur Kerja

```mermaid
flowchart LR
    A[4 file CSV] -->|Upload + skema eksplisit| B[(BigQuery<br/>dataset kimia_farma)]
    B --> C[Data Quality Check<br/>01_data_quality_check.sql]
    C --> D[Tabel Analisa<br/>02_create_kf_analisa.sql]
    D --> E[Validasi<br/>03_validation_kf_analisa.sql]
    E --> F[Looker Studio<br/>Dashboard]
    F --> G[Insight &<br/>Rekomendasi]
```

1. **Import** — 4 CSV dimuat ke BigQuery dengan **skema eksplisit** (bukan auto-detect) agar tipe data konsisten.
2. **Data Quality Check** — validasi jumlah baris, tipe data, keunikan kunci, dan orphan keys sebelum JOIN.
3. **Transformasi** — JOIN tabel fakta & dimensi, kalkulasi metrik bisnis, simpan sebagai `kf_analisa`.
4. **Validasi** — memastikan tidak ada duplikasi atau NULL setelah JOIN, serta logika laba benar.
5. **Visualisasi** — dashboard Looker Studio terhubung langsung ke `kf_analisa`.

---

## ✅ Data Quality Check

| Pemeriksaan | Hasil | Tindakan |
|---|---|---|
| NULL di seluruh kolom | 0 | — |
| Duplikat `transaction_id`, `branch_id`, `product_id` | 0 | Aman untuk LEFT JOIN |
| Transaksi tanpa pasangan cabang/produk (orphan keys) | 0 | — |
| Format `date` | STRING `M/D/YYYY` | Dikonversi dengan `PARSE_DATE('%m/%d/%Y', date)` |
| `discount_percentage` | Pecahan 0–0,15 | Rumus memakai `(1 - discount_percentage)` |
| `price` transaksi vs harga master produk | Identik 100% | `actual_price` diambil dari `kf_product` |
| Kombinasi `branch_id` + `product_id` di `kf_inventory` | Tidak unik | **Tidak di-JOIN** agar transaksi tidak tergandakan |

---

## 🧮 Tabel Analisa & Logika Bisnis

Tabel `kf_analisa` (grain: **1 baris = 1 transaksi**) dibangun dengan `LEFT JOIN` dari `kf_final_transaction` ke `kf_kantor_cabang` dan `kf_product`. Query lengkap: [`sql/02_create_kf_analisa.sql`](sql/02_create_kf_analisa.sql).

### Kolom

`transaction_id` · `date` · `branch_id` · `branch_name` · `kota` · `provinsi` · `rating_cabang` · `customer_name` · `product_id` · `product_name` · `actual_price` · `discount_percentage` · `persentase_gross_laba` · `nett_sales` · `nett_profit` · `rating_transaksi`

### Persentase Gross Laba

| Harga Obat | Laba |
|---|---:|
| ≤ Rp 50.000 | 10% |
| > Rp 50.000 – Rp 100.000 | 15% |
| > Rp 100.000 – Rp 300.000 | 20% |
| > Rp 300.000 – Rp 500.000 | 25% |
| > Rp 500.000 | 30% |

### Rumus

```
nett_sales  = actual_price × (1 − discount_percentage)
nett_profit = nett_sales × persentase_gross_laba
```

> **Asumsi:** `nett_profit` dihitung dari `nett_sales` (pendapatan setelah diskon), karena itulah nilai yang benar-benar diterima perusahaan.

**Contoh:** harga Rp 118.700, diskon 5% → nett sales Rp 112.765 → laba 20% → nett profit **Rp 22.553**.

---

## 📈 Ringkasan Hasil, Insight & Rekomendasi

| Tahun | Transaksi | Nett Sales (Rp) | Nett Profit (Rp) | Pertumbuhan Sales |
|---|---:|---:|---:|---:|
| 2020 | 168.651 | 80.437.605.040 | 22.842.355.150 | — |
| 2021 | 167.697 | 80.037.846.824 | 22.731.171.470 | −0,50% |
| 2022 | 168.642 | 80.578.445.844 | 22.883.598.883 | +0,68% |
| 2023 | 167.468 | 80.117.292.611 | 22.757.862.558 | −0,57% |
| **Total** | **672.458** | **321.171.190.319** | **91.214.988.060** | |

- Pendapatan **relatif stagnan** di kisaran Rp 80 miliar/tahun, dengan puncak pada 2022.
- **Margin nett profit ≈ 28,4%** dari nett sales.

### 💡 Insight Utama
1. **Pendapatan stagnan** di ±Rp80 miliar/tahun (2020–2023), dengan margin nett profit stabil di **28,4%**.
2. **Produktivitas per cabang seragam** (±390 transaksi/cabang). Jawa Barat unggul (29,6% transaksi) karena memiliki 510 cabang, bukan karena cabangnya lebih produktif.
3. **Obat > Rp500 ribu** mencakup 52% transaksi, tetapi menyumbang **80% profit**.
4. **Rating cabang tidak berkorelasi** dengan rating transaksi (r = 0,02). Ada 96 cabang berating 5.0 yang rating transaksinya hanya ±3,9.

### 🎯 Rekomendasi
1. **Ekspansi cabang** ke provinsi yang belum terjangkau (Lampung, Bengkulu, Sulawesi Barat) dan provinsi dengan cabang sedikit.
2. **Jaga ketersediaan obat premium** (> Rp500 ribu) dan tinjau kebijakan diskon pada segmen ini.
3. **Audit layanan** di 5 cabang dengan kesenjangan rating terbesar: Tarakan, Batam, Tomohon, Pangkalpinang, Mataram.
4. Ganti diskon merata dengan **program loyalitas** untuk 42% pelanggan yang berbelanja ulang.

---

## 📊 Dashboard

🔗 **[Buka dashboard interaktif](https://datastudio.google.com/reporting/806cbd52-d10a-49ff-b712-970f489c4ddf)**

### Halaman 1: Overview
![Dashboard Overview](assets/dashboard.png)

### Halaman 2: Analisis Eksploratif
![Dashboard Eksploratif](assets/dashboard_eksploratif.png)

Komponen: judul, summary (KPI), filter control, snapshot data, perbandingan pendapatan tahunan, Top 10 total transaksi & nett sales per provinsi, Top 5 cabang dengan rating cabang tertinggi namun rating transaksi terendah, geo map total profit per provinsi, serta analisis eksploratif tambahan.

---

## 📁 Struktur Repository

```
kimia-farma-performance-analytics/
├── README.md
├── sql/
│   ├── 01_data_quality_check.sql     # Validasi 4 tabel mentah
│   ├── 02_create_kf_analisa.sql      # Pembuatan tabel analisa
│   └── 03_validation_kf_analisa.sql  # Validasi tabel analisa
└── assets/
    ├── dashboard.png                 # Screenshot dashboard (Overview)
    └── dashboard_eksploratif.png     # Screenshot dashboard (Analisis Eksploratif)
```

---

## ▶️ Cara Menjalankan Ulang

1. Buat project GCP dan dataset `kimia_farma` di BigQuery.
2. Impor 4 file CSV sebagai tabel dengan nama yang sama (tanpa `.csv`), *header rows to skip* = 1, dan skema berikut:

   ```
   kf_final_transaction : transaction_id:STRING, date:STRING, branch_id:INTEGER, customer_name:STRING, product_id:STRING, price:INTEGER, discount_percentage:FLOAT, rating:FLOAT
   kf_kantor_cabang     : branch_id:INTEGER, branch_category:STRING, branch_name:STRING, kota:STRING, provinsi:STRING, rating:FLOAT
   kf_product           : product_id:STRING, product_name:STRING, product_category:STRING, price:INTEGER
   kf_inventory         : Inventory_ID:STRING, branch_id:INTEGER, product_id:STRING, product_name:STRING, opname_stock:INTEGER
   ```

3. Ganti `rakamin-kf-analytics-516202` di file SQL dengan Project ID Anda.
4. Jalankan file SQL secara berurutan: `01` → `02` → `03`.

---

## 👤 Author

**Ambarwati Liliana Ayu** — Big Data Analytics Intern, Kimia Farma × Rakamin Academy

[LinkedIn](https://www.linkedin.com/in/ambarwati-liliana-ayu) · [GitHub](https://github.com/lilianaambar)
