# Re&Pair

Nama Aplikasi: **Re&Pair**
<br><br>

## Nama & NPM Anggota Kelompok:
1. Aisha Ibnaty Zahira (2506624726)
2. Hafizuddin Dzaki Azzam (2506597220)
3. Naila Salsabila (2506620702)
4. Noe Andrew JM. Silalahi (2506621440)
5. Rasya Azyan Kautsar (2506538981)
<br><br>

## Deskripsi Aplikasi
**Re&Pair** merupakan sebuah aplikasi web dan mobile untuk mempertemukan barang-barang bekas yang tidak terpakai dengan pemilik baru yang lebih membutuhkan. Tujuan utama dari aplikasi ini adalah untuk meminimalisir produksi sampah dari barang-barang yang dapat dimanfaatkan kembali. Re&Pair hadir untuk memberikan nilai tambah suatu barang pada tangan orang-orang yang tepat.
<br><br>

## Proses Bisnis Utama
- User membuat akun dan menyertakan media sosial yang dapat dihubungi
- User 1 membuat Post (berisi informasi barang yang ingin diberikan dan didapatkan)
- User 2 melakukan Bid (pengajuan) untuk menukar (berisi pengajuan dan barang atau jasa yang dapat ditawarkan)
- User 1 menyetujui Bid (pengajuan)
- User 1 menghubungi User 2 via aplikasi media sosial (External Business Process)
- User 2 menerima informasi (via Aplikasi)
- User 1 & 2 mencapai kesepakatan
<br><br>

## Unique Selling Point (USP)
Pada Re&Pair, seluruh transaksi akan dilaksanakan dalam bentuk barter/sukarela (donasi), sehingga user dapat memilih barang/jasa lainnya sesuai dengan kebutuhan saat itu.
<br><br>

## User Role & Persona
- User Role: hanya 1 (tidak termasuk _superadmin_), jadi setiap orang dapat membuat post dan mengajukan penawaran barter.
- User Persona: siswa, mahasiswa, dan pekerja dengan range usia 15 s.d. 30 tahun di Kota Depok.
<br><br>

## Kompetitor
1. Aplikasi E-Commerce (Tokopedia, Shopee, Blibli, dan lainnya)
2. Aplikasi Barter Daring (Belum ada aplikasi skala Produksi)
3. Forum Media Sosial (Facebook Marketplace dan lainnya)
<br><br>

## MVP (Minimum Viable Product)
1.  Halaman Login/Register dan Profil & Setting (PIC: Noe Andrew JM. Silalahi)
Modul ini menangani pendaftaran, tampilan landing, login, Lengkapi Profil, dan Settings menyesuaikan layar mobile. Navbar bersama menampilkan Home, Cart, Posts, dan Settings; berada di bawah pada mobile.

<hr>

2. Modul Barter / Main Page (PIC: Aisha Ibnaty Zahira)
Pada modul ini, user dapat melihat seluruh barang yang sedang ditawarkan oleh pengguna lainnya, beberapa fitur yang dibutuhkan adalah Search Bar, Halaman Rekomendasi (berisi card barang-barang rekomendasi), Card Barang yang ditawarkan (berisi informasi singkat berupa Foto, Nama Barang, Kondisi Kelayakan, dan Tombol Keranjang), Filter, Tombol & Menu Post Barang

<hr>

3. Modul Detail Barter (PIC: Rasya Azyan Kautsar)
Pada modul ini, user dapat melakukan business process utama untuk menukar barang dengan barang/jasa lainnya, dengan komponen berupa halaman Detail Barang (seperti Foto, Nama, Deskripsi, Kondisi Kelayakan Barang, Barang/Jasa yang ingin didapatkan (opsional), Lokasi Titik Temu, Deadline Penawaran, Tombol Keranjang, dan Tombol Ajukan Penawaran beserta dengan menu pengajuan barang).

<hr>

4. Modul Keranjang (PIC: Naila Salsabila)
### a. Alur Pengguna
1. Pengguna menekan tombol Keranjang pada barang yang dipilih melalui aplikasi mobile.
2. Sistem menyimpan barang ke dalam keranjang pengguna.
3. Pengguna membuka halaman Keranjang melalui menu navigasi aplikasi.
4. Pengguna dapat mencari barang berdasarkan nama dan lokasi.
5. Pengguna dapat menandai atau membatalkan tanda favorit pada barang.
6. Pengguna dapat melihat detail barang atau menghapus barang dari keranjang.

### b. Detail CRUD
- **Create:** Menambahkan barang barter ke dalam keranjang melalui aplikasi mobile. Sistem mencegah duplikasi barang dan pengguna tidak dapat menyimpan barang miliknya sendiri.
- **Read:** Menampilkan daftar barang yang tersimpan dalam keranjang beserta foto, nama, deskripsi, kondisi, lokasi, dan status barang melalui tampilan mobile.
- **Update:** Mengubah status favorit barang dengan menekan ikon favorit pada kartu barang.
- **Delete:** Menghapus barang dari keranjang melalui tombol hapus yang disertai konfirmasi sebelum penghapusan dilakukan.

<hr>

5. Modul Daftar Post (PIC: Hafizuddin Dzaki Azzam)
Pada modul ini, user dapat melihat seluruh post yang pernah dibuat, menghapus post, dan melihat siapa saja yang membuat pengajuan dari barang tersebut beserta detail informasi (Nama User, Domisili, dan Barang yang  ditawarkan)
  
<hr>

### Fitur lain yang dapat dibangun (Nice To Have Features)
1. Modul Peta Persebaran Lokasi Service Barang
Dengan Modul ini, user diharapkan akan berpikir dua kali untuk membuang barang-barang yang rusak, selama barang masih dapat digunakan, maka pasti akan ada jalan untuk tidak membuang barang tersebut.

2. Modul Forum
Dengan modul ini, harapannya user bisa berinteraksi dengan user lainnya untuk mencari barang bekas secara khusus sesuai kebutuhan, atau sekadar untuk mengajukan pertanyaan yang berkaitan dengan barang bekas yang dimiliki.
<br><br>

## List API
- Google OAuth 2.0 / OpenID Connect (Noe): Autentikasi akun Google untuk pendaftaran dan login RePair
- BogorTech API Wilayah Indonesia (Noe): Pencarian kota/kabupaten beserta provinsi dan kode wilayah untuk domisili pengguna
- DummyJSON Products API (Noe): Sumber dataset awal 50 barang barter
<br><br>

## Link Proyek
**Link Figma:** https://www.figma.com/design/DECET1J0NLpkkESRoc5YL0/PBP-%7C-Re.Pair?node-id=0-1&t=ETOfeGihmOFiVStt-1

**Link APK:** _menyusul_
