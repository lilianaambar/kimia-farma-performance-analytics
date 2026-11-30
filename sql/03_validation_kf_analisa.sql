/* =========================================================================
   File    : 03_validation_kf_analisa.sql
   Project : Performance Analytics Kimia Farma 2020–2023
   Tujuan  : Memvalidasi tabel kf_analisa setelah dibuat.
   Catatan : Jalankan per blok (blok query lalu klik Run).
   ========================================================================= */


-- -------------------------------------------------------------------------
-- V1. Jumlah baris tidak berubah setelah JOIN (tidak ada duplikasi)
-- Target: total_baris = trx_unik = 672.458
-- -------------------------------------------------------------------------
SELECT COUNT(*) AS total_baris, COUNT(DISTINCT transaction_id) AS trx_unik
FROM `rakamin-kf-analytics-516202.kimia_farma.kf_analisa`;


-- -------------------------------------------------------------------------
-- V2. Tidak ada NULL akibat JOIN atau gagal parsing tanggal
-- Target: 0 | 0 | 0
-- -------------------------------------------------------------------------
SELECT
  COUNTIF(branch_name IS NULL)  AS cabang_tidak_ketemu,
  COUNTIF(product_name IS NULL) AS produk_tidak_ketemu,
  COUNTIF(date IS NULL)         AS tanggal_gagal_parse
FROM `rakamin-kf-analytics-516202.kimia_farma.kf_analisa`;


-- -------------------------------------------------------------------------
-- V3. Distribusi tingkat laba (memastikan CASE WHEN benar)
-- harga_max tiap tingkat tidak boleh melewati batas atasnya
-- -------------------------------------------------------------------------
SELECT
  persentase_gross_laba,
  MIN(actual_price) AS harga_min,
  MAX(actual_price) AS harga_max,
  COUNT(*)          AS jumlah_transaksi
FROM `rakamin-kf-analytics-516202.kimia_farma.kf_analisa`
GROUP BY persentase_gross_laba
ORDER BY persentase_gross_laba;


-- -------------------------------------------------------------------------
-- V4. Total per tahun (sanity check bisnis)
-- -------------------------------------------------------------------------
SELECT
  EXTRACT(YEAR FROM date) AS tahun,
  COUNT(*)                AS jumlah_transaksi,
  ROUND(SUM(nett_sales))  AS total_nett_sales,
  ROUND(SUM(nett_profit)) AS total_nett_profit
FROM `rakamin-kf-analytics-516202.kimia_farma.kf_analisa`
GROUP BY tahun
ORDER BY tahun;
