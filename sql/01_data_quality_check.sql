/* =========================================================================
   File    : 01_data_quality_check.sql
   Project : Performance Analytics Kimia Farma 2020–2023
   Tujuan  : Memvalidasi 4 tabel mentah hasil impor CSV sebelum di-JOIN.
   Catatan : Jalankan per blok (blok query lalu klik Run).
   ========================================================================= */


-- -------------------------------------------------------------------------
-- DQ1. Jumlah baris per tabel (dibandingkan dengan jumlah baris file CSV)
-- Target: kf_final_transaction 672.458 | kf_inventory 1.035.000
--         kf_kantor_cabang 1.725 | kf_product 150
-- -------------------------------------------------------------------------
SELECT table_id, row_count
FROM `rakamin-kf-analytics-516202.kimia_farma.__TABLES__`
ORDER BY table_id;


-- -------------------------------------------------------------------------
-- DQ2. Konsistensi tipe data kolom kunci JOIN di semua tabel
-- branch_id harus INT64 dan product_id harus STRING di setiap tabel
-- -------------------------------------------------------------------------
SELECT table_name, column_name, data_type
FROM `rakamin-kf-analytics-516202.kimia_farma.INFORMATION_SCHEMA.COLUMNS`
WHERE column_name IN ('branch_id', 'product_id')
ORDER BY column_name, table_name;


-- -------------------------------------------------------------------------
-- DQ3. Keunikan primary key
-- Kunci tabel dimensi WAJIB unik, jika tidak LEFT JOIN akan menggandakan baris
-- Lolos jika total_baris = id_unik
-- -------------------------------------------------------------------------
SELECT 'kf_final_transaction' AS tabel, COUNT(*) AS total_baris, COUNT(DISTINCT transaction_id) AS id_unik
FROM `rakamin-kf-analytics-516202.kimia_farma.kf_final_transaction`
UNION ALL
SELECT 'kf_kantor_cabang', COUNT(*), COUNT(DISTINCT branch_id)
FROM `rakamin-kf-analytics-516202.kimia_farma.kf_kantor_cabang`
UNION ALL
SELECT 'kf_product', COUNT(*), COUNT(DISTINCT product_id)
FROM `rakamin-kf-analytics-516202.kimia_farma.kf_product`;


-- -------------------------------------------------------------------------
-- DQ4. Orphan keys: transaksi yang tidak punya pasangan di tabel dimensi
-- Target: 0 dan 0
-- -------------------------------------------------------------------------
SELECT
  COUNTIF(c.branch_id IS NULL)  AS branch_tidak_ditemukan,
  COUNTIF(p.product_id IS NULL) AS product_tidak_ditemukan
FROM `rakamin-kf-analytics-516202.kimia_farma.kf_final_transaction` AS t
LEFT JOIN `rakamin-kf-analytics-516202.kimia_farma.kf_kantor_cabang` AS c
  ON t.branch_id = c.branch_id
LEFT JOIN `rakamin-kf-analytics-516202.kimia_farma.kf_product` AS p
  ON t.product_id = p.product_id;


-- -------------------------------------------------------------------------
-- DQ5. Rentang tanggal & nilai numerik pada tabel transaksi
-- Kolom date tersimpan sebagai STRING berformat 'M/D/YYYY' → dicek via PARSE_DATE
-- Target: 2020-01-01 s.d. 2023-12-30 | diskon 0–0.15 (pecahan) | rating 3–5
-- -------------------------------------------------------------------------
SELECT
  MIN(PARSE_DATE('%m/%d/%Y', date)) AS tgl_awal,
  MAX(PARSE_DATE('%m/%d/%Y', date)) AS tgl_akhir,
  MIN(price)               AS harga_min,
  MAX(price)               AS harga_max,
  MIN(discount_percentage) AS diskon_min,
  MAX(discount_percentage) AS diskon_max,
  MIN(rating)              AS rating_min,
  MAX(rating)              AS rating_max
FROM `rakamin-kf-analytics-516202.kimia_farma.kf_final_transaction`;


-- -------------------------------------------------------------------------
-- DQ6. Konsistensi harga: price di transaksi vs harga master produk
-- Target: 0 → actual_price aman diambil dari kf_product
-- -------------------------------------------------------------------------
SELECT COUNTIF(t.price != p.price) AS harga_tidak_sama
FROM `rakamin-kf-analytics-516202.kimia_farma.kf_final_transaction` AS t
JOIN `rakamin-kf-analytics-516202.kimia_farma.kf_product` AS p
  ON t.product_id = p.product_id;


-- -------------------------------------------------------------------------
-- DQ7. Alasan kf_inventory TIDAK di-JOIN ke tabel analisa
-- Kombinasi branch_id + product_id berulang → JOIN akan menggandakan transaksi
-- -------------------------------------------------------------------------
SELECT
  COUNT(*)                                           AS total_baris,
  COUNT(DISTINCT CONCAT(branch_id, '-', product_id)) AS kombinasi_unik
FROM `rakamin-kf-analytics-516202.kimia_farma.kf_inventory`;
