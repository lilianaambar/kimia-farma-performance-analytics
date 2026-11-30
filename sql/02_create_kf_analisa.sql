/* =========================================================================
   File    : 02_create_kf_analisa.sql
   Project : Performance Analytics Kimia Farma 2020–2023
   Tujuan  : Membuat tabel analisa (kf_analisa) dari hasil JOIN 3 tabel,
             lengkap dengan kalkulasi persentase laba, nett sales, nett profit.
   Grain   : 1 baris = 1 transaksi
   Sumber  : kf_final_transaction (fakta), kf_kantor_cabang & kf_product (dimensi)
   ========================================================================= */

CREATE OR REPLACE TABLE `rakamin-kf-analytics-516202.kimia_farma.kf_analisa` AS

WITH base AS (
  SELECT
    t.transaction_id,
    PARSE_DATE('%m/%d/%Y', t.date)  AS date,          -- STRING 'M/D/YYYY' → DATE
    t.branch_id,
    c.branch_name,
    c.kota,
    c.provinsi,
    c.rating                         AS rating_cabang,
    t.customer_name,
    t.product_id,
    p.product_name,
    p.price                          AS actual_price,
    t.discount_percentage,

    -- Persentase laba berdasarkan tingkatan harga obat.
    -- CASE dievaluasi berurutan: setiap WHEN otomatis berarti "> batas sebelumnya".
    CASE
      WHEN p.price <=  50000 THEN 0.10
      WHEN p.price <= 100000 THEN 0.15
      WHEN p.price <= 300000 THEN 0.20
      WHEN p.price <= 500000 THEN 0.25
      ELSE 0.30
    END                              AS persentase_gross_laba,

    t.rating                         AS rating_transaksi
  FROM `rakamin-kf-analytics-516202.kimia_farma.kf_final_transaction` AS t
  LEFT JOIN `rakamin-kf-analytics-516202.kimia_farma.kf_kantor_cabang` AS c
    ON t.branch_id = c.branch_id
  LEFT JOIN `rakamin-kf-analytics-516202.kimia_farma.kf_product` AS p
    ON t.product_id = p.product_id
)

SELECT
  transaction_id,
  date,
  branch_id,
  branch_name,
  kota,
  provinsi,
  rating_cabang,
  customer_name,
  product_id,
  product_name,
  actual_price,
  discount_percentage,
  persentase_gross_laba,
  ROUND(actual_price * (1 - discount_percentage), 2)                         AS nett_sales,   -- harga setelah diskon
  ROUND(actual_price * (1 - discount_percentage) * persentase_gross_laba, 2) AS nett_profit,  -- laba dari nett sales
  rating_transaksi
FROM base;
