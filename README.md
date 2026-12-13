# Marketplace UMKM: Apa yang Bikin Pelanggan Puas dan Kembali Belanja?

Analisis data transaksi marketplace Olist (Brasil, 2016-2018) menggunakan Excel (Power Query), SQL (SQLite), dan Power BI.

## Latar Belakang

Sebagai Junior Data Analyst di sebuah marketplace yang menghubungkan penjual kecil (UMKM) dengan pembeli di seluruh negara, saya diminta menyiapkan laporan untuk rapat bulanan manajer. Fokusnya: bagaimana tren penjualan, apa yang mendorong pendapatan, dan apakah pengiriman yang telat mempengaruhi kepuasan pelanggan serta kemauan mereka belanja lagi. Dataset yang dipakai adalah data publik Olist dari Brasil, dipilih karena strukturnya multi-tabel dan menyerupai pekerjaan analis sungguhan.

## Pertanyaan Bisnis

1. Bagaimana tren penjualan bulanan, dan kapan puncaknya?
2. Kategori produk mana yang paling besar kontribusi pendapatannya?
3. Apakah pengiriman telat membuat rating turun?
4. Wilayah (state) mana yang paling besar, dan di mana pengiriman paling lambat?
5. Berapa banyak pelanggan yang belanja lebih dari sekali (repeat customer)?
6. Metode pembayaran apa yang paling dominan?

## Dataset

[Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) (Kaggle). Sekitar 100 ribu order, 2016-2018, 9 file CSV, data transaksi asli yang sudah dianonimkan. File mentah tidak disertakan di repo karena ukurannya besar, silakan unduh dari tautan di atas dan letakkan di `data/raw/`.

## Tools

- **Excel + Power Query**: profiling dan pembersihan data
- **SQL (SQLite, DB Browser)**: analisis untuk menjawab 6 pertanyaan bisnis
- **Power BI Desktop**: dashboard interaktif 2 halaman

## Proses

**Cleaning (7 keputusan paling berdampak, dari total 20 keputusan di sheet *Catatan Keputusan*):**
1. **Hanya order `delivered` yang dihitung.** Status lain (canceled, unavailable, shipped, dst.) dibuang karena belum pasti menjadi pendapatan. 2.963 order (±3% dari 99.441) tidak ikut, termasuk 6 order canceled yang punya tanggal sampai (status dipercaya dibanding tanggal).
2. **Rentang data Januari 2017 sampai Agustus 2018** (acuan `order_purchase_timestamp`). Sep, Okt, dan Des 2016 hanya berisi 329 order, dan Sep-Okt 2018 hanya 20 order, jadi bulan itu belum lengkap dan membuat tren menyesatkan. Sekitar 267 order delivered di luar rentang dibuang (96.478 menjadi 96.211).
3. **Definisi Revenue = jumlah `price` dari `order_items`** untuk order delivered dalam rentang di atas, **tanpa `freight_value`** (ongkir bukan hasil penjualan barang), dalam real Brasil (BRL). Karena itu angkanya lebih kecil dari total `payment_value`, yang sudah termasuk ongkir.
4. **`delivery_days` dan `is_late`.** `delivery_days` = selisih hari penuh tanggal sampai dan tanggal order. `is_late` = 1 jika tanggal sampai lebih lambat dari estimasi, dibandingkan per hari (jam diabaikan, karena estimasi hanya berisi tanggal). 8 order delivered tanpa tanggal sampai tetap masuk revenue, tapi dikosongkan di kedua kolom (tidak ditebak).
5. **Review dirata-ratakan per `order_id`.** 543 order punya 2 review dan 4 order punya 3 review, sehingga tanpa penanganan akan terhitung dobel di rata-rata rating.
6. **Repeat customer dihitung dari `customer_unique_id`, bukan `customer_id`.** `customer_id` dibuat baru untuk tiap order (99.441 nilai unik), sedangkan `customer_unique_id` mewakili satu orang (96.096 nilai unik).
7. **Konversi tipe data dengan locale English (UK).** Tanggal berformat dd/MM/yyyy dan desimal berformat titik terbaca salah di locale komputer (99.33 terbaca 9933, revenue membengkak 100 kali). Masalah ini baru ketahuan saat memeriksa isi CSV hasil ekspor, karena indikator Error 0% tidak menangkapnya.

Daftar lengkap ada di `excel/olist_documentation.xlsx`, sheet *Catatan Keputusan*.

**Analisis:**
- 6 query SQL, satu per pertanyaan, lengkap dengan komentar, ada di `sql/analysis.sql`.
- Setiap hasil dicek silang (mis. total revenue per bulan harus sama dengan total per kategori) untuk menghindari angka ganda akibat JOIN.
- Dashboard 2 halaman: Overview (KPI, tren, kategori) dan Pengiriman dan Kepuasan (rating telat vs tepat waktu, state, durasi kirim).

## Temuan Utama

1. **Keterlambatan menjatuhkan rating hampir separuh.** Order tepat waktu berating rata-rata 4,29, yang telat 2,27 (turun sekitar 47%). Order telat hanya sekitar 6,8% dari order terkirim, tapi dampaknya besar. *Saran:* beri peringatan ke seller untuk order yang mendekati estimasi, dan jadikan % tepat waktu sebagai KPI seller.
2. **Pelanggan jarang kembali.** Hanya 2.789 dari 93.104 pelanggan unik (sekitar 3%) yang order lebih dari sekali, jadi sekitar 97% belanja sekali saja. *Saran:* kirim voucher atau rekomendasi 2-4 minggu setelah order pertama, prioritaskan pelanggan yang puas.
3. **Revenue terpusat di SP.** São Paulo menyumbang sekitar 5,06 juta dari 13,18 juta (±38%); SP, RJ, dan MG bersama sekitar 53%. *Saran:* garap state peringkat 4-10 (RS, PR, SC, BA).
4. **Wilayah terpencil jauh lebih lambat.** Rata-rata durasi kirim 12,1 hari, tetapi RR 29,5, AP 26,7, AM 26,0, AL 24,0, PA 23,3 hari. *Saran:* estimasi tiba yang realistis dan kerja sama kurir lokal.
5. **Penjualan tumbuh, puncak di November 2017.** Revenue bulanan naik dari sekitar 0,1 juta (Jan 2017) ke sekitar 1,0 juta (Nov 2017), lalu mendatar di 0,85-0,98 juta pada 2018. *Saran:* siapkan stok dan logistik sebelum puncak musim.

Ringkasan KPI: Total Revenue 13,18 juta, 96 ribu order, AOV 137, rating rata-rata 4,16, 93,2% tepat waktu, durasi kirim rata-rata 12,1 hari. (Satuan uang: real Brasil.)

## Screenshot Dashboard

![Halaman 1: Overview](dashboard/page1_overview.png)
![Halaman 2: Pengiriman dan Kepuasan](dashboard/page2_delivery.png)

## Keterbatasan

Data hanya mencakup Januari 2017 sampai Agustus 2018, jadi tidak menggambarkan kondisi terkini maupun pola musiman lebih dari satu tahun. Tidak ada data biaya modal atau operasional, sehingga profit tidak bisa dihitung, hanya revenue. State kecil seperti RR dan AP punya order sangat sedikit, sehingga rata-rata durasi kirimnya mudah bias. Analisis ini menunjukkan hubungan antara keterlambatan dan rating, bukan bukti sebab-akibat murni.

## Cara Membuka File

- `dashboard/olist_dashboard.pbix`: buka dengan **Power BI Desktop** (gratis, Windows).
- `sql/analysis.sql`: buka dengan DB Browser for SQLite atau editor teks. File database (`olist.db`) tidak disertakan karena bisa dibuat ulang: di DB Browser, buat database baru, lalu *File → Import → Table from CSV file* untuk tiap file di `data/clean/` (pilih pemisah `;`), kemudian jalankan query di `analysis.sql`.
- `excel/olist_documentation.xlsx`: dokumentasi data, berisi profil data, catatan keputusan (20 keputusan cleaning), dan data dictionary (kolom tiap tabel, tabel bersih, relasi antar tabel).
- `data/raw/`: kosong, unduh dari Kaggle (tautan di atas).
