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

### a. Alur Pengguna
1. Pengguna membuka aplikasi mobile dan melihat halaman landing yang menyediakan pilihan Login dan Register.
2. Pengguna yang belum memiliki akun memilih Register, mengisi data pendaftaran, lalu mengirimkan formulir untuk membuat akun baru.
3. Pengguna memilih Login dan memasukkan username serta password. Sistem memvalidasi kredensial dan membuat sesi pengguna jika autentikasi berhasil.
4. Pengguna melengkapi profil, termasuk domisili dan informasi media sosial yang dapat dihubungi untuk keperluan barter.
5. Pengguna mengakses halaman Home, Cart, Posts, dan Settings melalui navbar di bagian bawah layar mobile.
6. Pengguna membuka Settings untuk melihat data profil, mengubah informasi yang diperlukan, lalu menyimpan perubahan.
7. Pengguna menekan tombol Logout untuk mengakhiri sesi dan kembali ke halaman Login.

### b. Detail CRUD
- **Create:** Membuat akun baru melalui halaman Register dan membuat sesi autentikasi melalui halaman Login. Pengguna juga mengisi data profil awal melalui halaman Lengkapi Profil.
- **Read:** Menampilkan data profil pengguna yang sedang login, termasuk identitas, domisili, dan informasi media sosial, melalui halaman Profil & Settings.
- **Update:** Mengubah dan menyimpan data profil melalui halaman Lengkapi Profil atau Settings agar informasi pengguna tetap sesuai dengan kebutuhan barter.
- **Delete:** Menghapus sesi autentikasi melalui tombol Logout sehingga pengguna perlu login kembali untuk mengakses fitur yang memerlukan autentikasi.

### c. Rancangan Integrasi API
Daftar berikut merupakan rancangan endpoint untuk integrasi modul mobile dengan backend. Implementasinya perlu disesuaikan dengan endpoint yang tersedia pada backend.

**Login**

Membuat sesi pengguna menggunakan *request* `POST /accounts/loginapp` untuk mengautentikasi username dan password yang diisi melalui halaman Login.

**Register**

Membuat akun baru menggunakan *request* `POST /accounts/registerapp` untuk mengirimkan data pendaftaran dari halaman Register ke backend.

**Logout**

Menggunakan *request* `POST /accounts/logoutapp` untuk mengakhiri sesi pengguna dan mengembalikan pengguna ke halaman Login.

**Profil & Settings**

- Menggunakan *request* `GET /accounts/profileapp` untuk mendapatkan data profil pengguna yang sedang login dan menampilkannya pada halaman Profil & Settings.
- Menggunakan *request* `POST /accounts/profileapp` untuk mengirimkan data dari halaman Lengkapi Profil atau menyimpan perubahan profil melalui Settings, termasuk domisili dan informasi media sosial.

### d. Implementasi Awal Mobile

Modul berada di folder `lib/accounts/`, dengan halaman landing, Login, Register, Lengkapi Profil, serta Profil & Settings. Jalankan `flutter run` dari folder proyek, lalu tekan tombol **Akun** di halaman utama untuk membukanya.

Versi awal menggunakan **demo lokal**: pengguna dapat mendaftar, login, mengisi dan mengedit profil, serta logout. Akun dan profil hanya tersimpan di memori selama aplikasi berjalan dan akan hilang setelah aplikasi dihentikan atau di-*hot restart*. Endpoint pada bagian c belum dipanggil; integrasi backend dan API eksternal masih menjadi tahap berikutnya.

Akses **Akun** ditambahkan melalui `lib/main.dart`. Folder `lib/shared/` tetap utuh, sehingga kartu **Profile** pada navigasi bersama belum dihubungkan ke modul ini. Dokumentasi struktur dan cara mencoba modul tersedia di [README modul Accounts](lib/accounts/README.md).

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

### a. Alur Pengguna
1. Pengguna membuka menu **Posts** untuk melihat daftar barang yang pernah diposting dari akunnya.
2. Aplikasi meminta daftar post milik pengguna yang sedang masuk, lalu menampilkan foto, nama barang, deskripsi, lokasi, kondisi, status barter, dan jumlah pengajuan.
3. Pengguna dapat mencari post berdasarkan kata kunci serta menyaring daftar berdasarkan lokasi, kondisi, atau status. Daftar ditampilkan per halaman.
4. Pengguna membuka detail pengajuan pada salah satu post untuk melihat nama dan domisili penawar serta barang yang ditawarkan.
5. Pengguna dapat menghapus post yang masih tersedia. Post yang sedang dinegosiasikan atau sudah dibarter tidak dapat dihapus.

### b. Detail CRUD
- **Create:** Membuat post barang dengan nama, deskripsi, foto, lokasi, kategori, kondisi, dan barang yang ingin didapatkan sebagai barter. Post baru menjadi milik pengguna yang sedang masuk dan berstatus tersedia.
- **Read:** Mengambil daftar post milik pengguna yang sedang masuk, termasuk informasi barang, status, jumlah pengajuan, dan penanda halaman. Detail pengajuan diambil secara terpisah untuk post yang dipilih.
- **Update:** Mengubah data post yang masih berstatus tersedia. Post dalam proses negosiasi atau sudah dibarter tidak dapat diubah.
- **Delete:** Menghapus post yang masih berstatus tersedia. Penghapusan post juga menghapus pengajuan yang terkait. Post dalam proses negosiasi atau sudah dibarter tidak dapat dihapus.

### c. Rancangan Integrasi API dengan Django REST Framework
**Mengambil daftar post**

- Menggunakan *request* ` GET /api/profile-post/posts/` untuk mengambil post dari database (akant menggunakan query tambahan untuk memfilter jenis post).

**Membuat post**

- Menggunakan *request* `POST /api/profile-post/posts/` untuk membuat post dan menyimpan dalam database.

**Mengubah post**

- Menggunakan *request* `PATCH /api/profile-post/posts/{post_id}/` untuk mengubah data post.

**Menghapus post**

- Menggunakan *request* `DELETE /api/profile-post/posts/{post_id}/` untuk menghapus post dari database.

**Melihat pengajuan untuk sebuah post**

- Menggunakan *request* `GET /api/profile-post/posts/{post_id}/offers/` untuk melihat pengajuan barter sebuah post.
  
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
