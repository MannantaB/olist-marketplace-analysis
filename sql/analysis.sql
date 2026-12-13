-- =====================================================================
-- analysis.sql : Analisis Olist Marketplace (6 pertanyaan bisnis)
-- Database  : SQLite (DB Browser for SQLite)
-- Tabel     : orders_clean, order_items_clean, products_clean,
--             reviews_clean, customers_clean, payments_clean
-- Cakupan   : orders_clean sudah berisi hanya order berstatus delivered,
--             Januari 2017 - Agustus 2018 (keputusan 1 dan 2). Jadi setiap
--             query yang di-JOIN ke orders_clean otomatis memakai cakupan itu.
-- Revenue   : jumlah price dari order_items, tanpa freight_value (keputusan 9).
-- Catatan   : nama kolom kategori di products_clean = product_category_final.
-- Satuan    : real Brasil (BRL).
-- =====================================================================


-- =====================================================================
-- Pertanyaan 1: Tren order dan pendapatan per bulan
-- =====================================================================
SELECT
    strftime('%Y-%m', o.order_purchase_timestamp) AS bulan,         -- '2017-10-02 10:56:00' -> '2017-10'
    COUNT(DISTINCT o.order_id)                    AS jumlah_order,  -- DISTINCT: 1 order bisa punya banyak item
    ROUND(SUM(i.price), 2)                        AS revenue        -- definisi Revenue: jumlah price
FROM orders_clean o
JOIN order_items_clean i ON i.order_id = o.order_id                 -- sambungkan order ke item-itemnya
GROUP BY bulan                                                      -- satu baris per bulan
ORDER BY bulan;
-- Catatan: kenapa COUNT(DISTINCT order_id), bukan COUNT(*)?
--   Setelah JOIN, order dengan 3 item menjadi 3 baris. COUNT(*) akan menghitung
--   item, bukan order. DISTINCT membuat tiap order dihitung sekali.
-- Hasil kunci:
--   Puncak revenue: November 2017, sebesar 987.765,37.
--   Tren naik dari Januari 2017 hingga November 2017, lalu berfluktuasi
--   dari Desember 2017 sampai Agustus 2018.

-- Cek 1a: jumlah baris harus 20 (Jan 2017 - Agu 2018).
-- Hasil cek: 20 baris, sesuai.

-- Cek 1b: jumlahkan kolom jumlah_order. Harus 96.211. Kalau lebih kecil,
--         ada order yang tidak punya item; query di bawah menghitungnya.
SELECT COUNT(*) AS order_tanpa_item
FROM orders_clean o
WHERE NOT EXISTS (SELECT 1 FROM order_items_clean i WHERE i.order_id = o.order_id);
-- Hasil cek: 0 order tanpa item, jadi total jumlah_order = 96.211, sesuai.

-- Total revenue (pembanding untuk Pertanyaan 2):
SELECT ROUND(SUM(i.price), 2) AS total_revenue
FROM orders_clean o
JOIN order_items_clean i ON i.order_id = o.order_id;


-- =====================================================================
-- Pertanyaan 2: Top 10 kategori berdasarkan pendapatan
-- =====================================================================
SELECT
    COALESCE(p.product_category_final, 'unknown') AS kategori,      -- jaga-jaga kalau produk tidak ketemu
    ROUND(SUM(i.price), 2)                        AS revenue,
    COUNT(DISTINCT o.order_id)                    AS jumlah_order
FROM orders_clean o
JOIN order_items_clean i ON i.order_id = o.order_id
LEFT JOIN products_clean p ON p.product_id = i.product_id           -- LEFT: item tidak hilang walau produknya tak ada
GROUP BY kategori
ORDER BY revenue DESC                                               -- DESC = terbesar dulu
LIMIT 10;                                                           -- ambil 10 teratas
-- Catatan: kenapa LEFT JOIN ke products?
--   Dengan JOIN biasa, item yang product_id-nya tidak ada di products_clean
--   hilang diam-diam, dan total revenue jadi lebih kecil dari Pertanyaan 1.
-- Hasil kunci:
--   Peringkat 1: health_beauty, revenue 1.229.557,50.
--   Peringkat 2: watches_gifts, revenue 1.163.465,91.

-- Cek 2 (aturan emas): jumlah revenue SEMUA kategori harus sama dengan
-- total_revenue di Pertanyaan 1. Jalankan tanpa LIMIT:
SELECT ROUND(SUM(revenue_per_kategori), 2) AS total_semua_kategori
FROM (
    SELECT SUM(i.price) AS revenue_per_kategori
    FROM orders_clean o
    JOIN order_items_clean i ON i.order_id = o.order_id
    LEFT JOIN products_clean p ON p.product_id = i.product_id
    GROUP BY COALESCE(p.product_category_final, 'unknown')
);
-- Hasil cek: total_semua_kategori = 13.181.027,13, sama dengan total_revenue
--   Pertanyaan 1, jadi tidak ada baris yang hilang atau ganda akibat JOIN.


-- =====================================================================
-- Pertanyaan 3: Rata-rata rating, order telat vs tepat waktu
-- =====================================================================
SELECT
    CASE WHEN o.is_late = 1 THEN 'Telat' ELSE 'Tepat waktu' END AS status_pengiriman,
    COUNT(*)                          AS jumlah_order,
    ROUND(AVG(r.avg_review_score), 2) AS rata_rata_rating
FROM orders_clean o
JOIN reviews_clean r ON r.order_id = o.order_id     -- hanya order yang punya review
WHERE o.is_late IS NOT NULL                         -- buang 8 order tanpa tanggal sampai (keputusan 3)
GROUP BY status_pengiriman;
-- Catatan: kenapa WHERE is_late IS NOT NULL?
--   Order dengan is_late kosong akan jatuh ke ELSE 'Tepat waktu' kalau tidak
--   dibuang, padahal kita tidak tahu apakah mereka telat atau tidak.
-- Catatan: kenapa satu baris review per order aman?
--   reviews_clean sudah dirata-ratakan per order (keputusan 10), jadi JOIN
--   tidak menggandakan baris.
-- Hasil kunci:
--   Rating tepat waktu 4,29 vs telat 2,27; selisih 2,02 poin.


-- =====================================================================
-- Pertanyaan 4: Pendapatan dan rata-rata durasi kirim per state
-- =====================================================================
WITH revenue_per_order AS (                 -- langkah 1: ringkas item menjadi 1 baris per order
    SELECT order_id, SUM(price) AS revenue
    FROM order_items_clean
    GROUP BY order_id
)
SELECT
    c.customer_state                AS state,
    COUNT(*)                        AS jumlah_order,
    ROUND(SUM(r.revenue), 2)        AS revenue,
    ROUND(AVG(o.delivery_days), 1)  AS rata_rata_hari_kirim
FROM orders_clean o
JOIN customers_clean c   ON c.customer_id = o.customer_id
JOIN revenue_per_order r ON r.order_id    = o.order_id              -- langkah 2: sekarang 1 baris per order
GROUP BY c.customer_state
ORDER BY revenue DESC;
-- Catatan: kenapa CTE (WITH) di atas?
--   Kalau order_items di-JOIN langsung, order dengan 3 item muncul 3 kali.
--   SUM(price) tetap benar, tapi AVG(delivery_days) jadi condong ke order
--   dengan banyak item. Meringkas ke 1 baris per order DULU, baru di-JOIN,
--   menjaga rata-rata tetap adil.
-- Catatan: AVG mengabaikan nilai kosong, jadi 8 order tanpa tanggal sampai
--   tidak mengganggu.
-- Hasil kunci:
--   Revenue terbesar: SP, 5.055.587,13.
--   Durasi kirim terlama: RR, rata-rata 29,5 hari.

-- Pertanyaan 4b: 5 state dengan pengiriman terlama
-- (jumlah_order ikut ditampilkan untuk melihat ukuran sampelnya)
SELECT
    c.customer_state                AS state,
    COUNT(*)                        AS jumlah_order,
    ROUND(AVG(o.delivery_days), 1)  AS rata_rata_hari_kirim
FROM orders_clean o
JOIN customers_clean c ON c.customer_id = o.customer_id
GROUP BY c.customer_state
ORDER BY rata_rata_hari_kirim DESC
LIMIT 5;
-- Hasil kunci: RR 29,5; AP 26,7; AM 26,0; AL 24,0; PA 23,3 hari.


-- =====================================================================
-- Pertanyaan 5: Persentase pelanggan yang order lebih dari sekali
-- =====================================================================
WITH per_pelanggan AS (
    SELECT c.customer_unique_id,                         -- orang sebenarnya (keputusan 14)
           COUNT(DISTINCT o.order_id) AS jumlah_order
    FROM orders_clean o
    JOIN customers_clean c ON c.customer_id = o.customer_id
    GROUP BY c.customer_unique_id
)
SELECT
    COUNT(*)                                                                         AS total_pelanggan,
    SUM(CASE WHEN jumlah_order > 1 THEN 1 ELSE 0 END)                                AS pelanggan_repeat,
    ROUND(100.0 * SUM(CASE WHEN jumlah_order > 1 THEN 1 ELSE 0 END) / COUNT(*), 2)   AS persen_repeat
FROM per_pelanggan;
-- Catatan: kenapa 100.0, bukan 100?
--   Di SQLite, pembagian dua bilangan bulat menghasilkan bilangan bulat
--   (3/100 = 0). 100.0 memaksa hasil desimal.
-- Catatan: kenapa customer_unique_id, bukan customer_id?
--   customer_id dibuat baru tiap order, jadi tidak akan pernah terlihat "kembali".
-- Hasil kunci:
--   2.789 dari 93.104 pelanggan unik order lebih dari sekali, sekitar 3%.
--   Artinya sekitar 97% pelanggan hanya belanja satu kali.
-- Catatan cakupan: hanya order delivered dalam rentang Jan 2017 - Agu 2018.


-- =====================================================================
-- Pertanyaan 6: Proporsi metode pembayaran
-- =====================================================================
WITH pay AS (                                  -- pembayaran hanya untuk order dalam cakupan
    SELECT p.order_id, p.payment_type, p.payment_value
    FROM payments_clean p
    JOIN orders_clean o ON o.order_id = p.order_id
),
total AS (
    SELECT COUNT(DISTINCT order_id) AS total_order,
           SUM(payment_value)       AS total_nilai
    FROM pay
)
SELECT
    pay.payment_type                                                      AS metode,
    COUNT(DISTINCT pay.order_id)                                          AS jumlah_order,
    ROUND(100.0 * COUNT(DISTINCT pay.order_id) / total.total_order, 2)    AS persen_order,   -- ukuran utama (keputusan 13)
    ROUND(SUM(pay.payment_value), 2)                                      AS total_nilai,
    ROUND(100.0 * SUM(pay.payment_value) / total.total_nilai, 2)          AS persen_nilai    -- pendamping
FROM pay, total
GROUP BY pay.payment_type
ORDER BY jumlah_order DESC;
-- Catatan: kenapa COUNT(DISTINCT order_id)?
--   Satu order bisa punya beberapa baris pembayaran (kartu + voucher).
-- Catatan: persen_order bisa berjumlah sedikit di atas 100% (keputusan 13);
--   persen_nilai pas 100%.
-- Hasil kunci:
--   Metode terbanyak: credit_card, 77,07% dari order.
--   Nilai pembayaran terbesar: credit_card, 12.063.100,59
--   (nilai ini termasuk ongkir, jadi tidak sama dengan Revenue).
