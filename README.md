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
Modul ini menangani Register, Login (username/password atau Google), Lengkapi Profil, serta Profil & Pengaturan yang disesuaikan untuk layar mobile. Setelah masuk, navbar bersama di bagian bawah menampilkan tab Home, Cart, Posts, dan Settings. Header bersama di bagian atas memuat tombol mode terang/gelap (Emerald Pine).

### a. Alur Pengguna
1. Pengguna membuka aplikasi dan melihat halaman Login. Halaman ini berisi form username dan password, tombol **Lanjutkan dengan Google**, dan tautan ke Register.
2. Pengguna baru memilih **Register** dan cukup mengisi username, password, dan konfirmasi password. Email tidak diminta dan dapat diisi nanti di Profil & Pengaturan. Akun langsung dibuat, sesi dimulai, lalu aplikasi membuka **Lengkapi Profil**.
3. Di **Lengkapi Profil**, pengguna dapat mengubah username, memilih lokasi dari daftar kota/kabupaten (BogorTech), dan memilih kategori barang favorit, lalu menekan **Simpan & Lanjutkan**. Pengguna juga dapat menekan **Lewati Dulu**.
4. Pengguna yang sudah punya akun memilih **Login** dengan username (atau email) dan password, lalu langsung masuk ke halaman utama.
5. Dengan **Lanjutkan dengan Google**, akun Google baru otomatis dibuatkan akun lalu diarahkan ke Lengkapi Profil. Akun yang sudah pernah masuk langsung menuju halaman utama tanpa mengisi apa pun, termasuk akun Register yang emailnya sama dengan email Google.
6. Pengguna berpindah antara Home, Cart, Posts, dan Settings melalui navbar bawah.
7. Tab **Settings** membuka **Profil & Pengaturan**: banner profil, data profil, statistik barter, dan kategori favorit. Pengguna dapat **Edit Profil**, mengatur **Preferensi**, mengubah password di **Keamanan**, atau **Hapus akun**.
8. Pengguna menekan **Keluar dari Akun** untuk mengakhiri sesi dan kembali ke halaman Login.

### b. Detail CRUD
- **Create:** Membuat akun baru melalui Register (username dan password) atau melalui Google. Sesi autentikasi dibuat melalui Login, Register, atau Google.
- **Read:** Menampilkan profil pengguna yang sedang login di Profil & Pengaturan. Data yang ditampilkan meliputi identitas, email, domisili, kontak, kategori favorit, preferensi, jumlah barang yang sudah dibarter, dan reputasi. Aplikasi juga membaca daftar kota/kabupaten untuk pilihan lokasi serta teks Syarat & Ketentuan dan Kebijakan Privasi.
- **Update:** Menyimpan data Lengkapi Profil, mengubah profil melalui Edit Profil, menyimpan preferensi (notifikasi email, visibilitas profil, bahasa), dan mengubah password.
- **Delete:** Menghapus akun secara permanen melalui **Hapus akun**, dengan konfirmasi password atau verifikasi ulang akun Google. Menghapus sesi melalui **Keluar dari Akun**.

### c. Integrasi API Django REST Framework

Aplikasi Flutter memakai API `accounts` milik proyek Django Re&Pair, yang dibangun dengan Django REST Framework (`accounts/api_views.py`, `accounts/api_serializers.py`, `accounts/api_urls.py`). Data akun dan profil disimpan di database yang sama dengan situs web, sehingga akun yang dibuat di aplikasi dapat dipakai di web, begitu pula sebaliknya. Kode HTTP di Flutter berada di `lib/accounts/services/account_api_service.dart`.

**Autentikasi sesi dan CSRF**

- Login disimpan di cookie sesi Django (`sessionid`). Di Android/iOS, `AccountApiService` menyimpan cookie sendiri. Di Flutter Web, browser yang menyimpannya karena *request* dikirim dengan `withCredentials`.
- Sebelum *request* `POST`/`PUT` pertama, aplikasi memanggil `GET /api/accounts/csrf/`, lalu mengirim token tersebut di header `X-CSRFToken`. Login, Register, dan Google mengembalikan `csrfToken` baru karena Django mengganti token saat login.
- Respons `401` berarti sesi sudah berakhir, dan aplikasi kembali ke halaman Login. Error validasi (`400`) dikirim per field, misalnya `{"username": ["Username ini sudah digunakan..."]}`, lalu ditampilkan di form.
- Modul lain (misalnya Posts) memakai `AccountApiService.moduleClient()` agar *request* mereka ikut membawa sesi dan token CSRF yang sama.

**Register, Login, Google, dan Logout**

- `POST /api/accounts/register/` dengan body `{"username", "password"}` untuk membuat akun dan langsung memulai sesi (`201`).
- `POST /api/accounts/login/` dengan body `{"username", "password"}` untuk memulai sesi. Field `username` juga menerima email.
- `POST /api/accounts/google/` dengan body `{"id_token"}` (Android) atau `{"code"}` (popup Google di web). Django memverifikasi token tersebut ke Google, lalu memulai sesi. Field `new_account` di respons menentukan tujuan berikutnya: `true` ke Lengkapi Profil, `false` ke halaman utama.
- `POST /api/accounts/logout/` untuk mengakhiri sesi.

Respons register, login, dan Google:

```json
{
  "csrfToken": "...",
  "profile": {
    "username": "noe", "email": "", "full_name": "", "domicile": "",
    "domicile_code": "", "social_contact": "", "preferred_categories": [],
    "is_complete": false
  },
  "new_account": true
}
```

`new_account` hanya dikirim oleh endpoint Google.

**Profil dan Lengkapi Profil**

- `GET /api/accounts/profile/` untuk membaca profil pengguna yang sedang login. Respons `401` berarti belum login. Endpoint ini dipakai saat aplikasi dibuka untuk melanjutkan sesi sebelumnya.
- `GET /api/accounts/regions/?q=depok` untuk mencari kota/kabupaten (BogorTech) bagi pilihan lokasi. Responsnya berbentuk `{"results": [{"code", "label"}]}`.
- `POST /api/accounts/profile/complete/` dengan body `{"username", "domicile", "domicile_code", "preferred_categories"}` untuk **Simpan & Lanjutkan** di Lengkapi Profil.
- `POST /api/accounts/profile/skip/` untuk **Lewati Dulu**.

**Profil & Pengaturan**

- `GET /api/accounts/settings/` untuk mengambil seluruh isi halaman: data profil, `initials`, preferensi, status akun Google, `items_exchanged`, `reputation_percent`, dan aturan password.
- `PUT /api/accounts/settings/profile/` dengan body `{"username", "full_name", "email", "domicile", "domicile_code", "preferred_categories", "birth_date", "social_contact"}` untuk **Edit Profil**.
- `PUT /api/accounts/settings/preferences/` dengan body `{"email_notifications", "profile_visibility", "language"}` untuk **Simpan Preferensi**.
- `POST /api/accounts/settings/password/` dengan body `{"old_password", "new_password1", "new_password2"}` untuk mengubah password. Sesi aplikasi tetap berlaku setelah password diubah.
- `POST /api/accounts/settings/delete/` dengan body `{"password", "confirm": true}` untuk menghapus akun secara permanen. Akun Google tanpa password mengirim `{"confirm": true, "id_token"}` atau `{"confirm": true, "code"}` dari akun Google yang sama.

Setiap aksi penyimpanan di Settings mengembalikan `{"detail": "<pesan berhasil>", "settings": {...}}`, sehingga halaman langsung diperbarui tanpa perlu dimuat ulang.

**Syarat & Ketentuan dan Kebijakan Privasi**

- `GET /api/legal/terms/` dan `GET /api/legal/privacy/` mengembalikan `{"slug", "title", "html"}`. Isinya dirender dari template yang sama dengan halaman `/terms/` dan `/privacy/` di web, sehingga teks di web dan aplikasi selalu sama.

### d. Menjalankan modul Akun

1. Di folder proyek Django (`re&pair`), jalankan `python manage.py runserver 0.0.0.0:8000`. Alamat `0.0.0.0` diperlukan agar Android Emulator dapat menjangkaunya melalui `10.0.2.2`.
2. Di folder proyek ini, jalankan `flutter run -d chrome --web-hostname=localhost --web-port=7357` untuk Chrome, atau `flutter run -d <id-emulator>` untuk Android.
3. Alamat server dipilih otomatis. Build debug memakai `http://localhost:8000` (atau `http://10.0.2.2:8000` di Android Emulator), sedangkan build release memakai `https://noe-andrew-repair.pws.cs.ui.ac.id`. Alamat lain dapat diatur dengan `--dart-define=API_BASE_URL=https://alamat-backend`.

Perintah lengkap, variabel `.env` (Google, BogorTech), dan cara menguji seluruh alur tersedia di [README modul Akun](lib/accounts/README.md).

### e. AI Disclosure

**1. Tools**
- Claude Sonnet 5.5 (claude.ai, web): alat utama.
- Claude Opus 5.5 (Claude Code di aplikasi Claude Desktop): membuat video promosi.
- GPT-6 Sol (VS Code).

**2. Prompt Strategy**
- Merancang alur tech stack serta integrasi web dan app.
- Menanyakan cara integrasi CI/CD.
- Membuat video promosi dengan bantuan skill dari repo GitHub [HyperFrames](https://github.com/heygen-com/hyperframes).

**3. Prompting Log**
- Membentuk struktur proyek: https://claude.ai/chat/2d364f31-92fb-499b-9eaa-92119de810d9
- Menanyakan cara integrasi CD: https://claude.ai/chat/52297ab6-20fa-4e0e-9bb3-282ecda3ec21 dan https://claude.ai/chat/56659c6d-aa10-4961-b9fb-f088c00cd4ee
- Bug fixing: GPT-6 Sol (dalam session VS Code).

### f. Kontribusi di luar modul saya

1. Navbar bersama: sendiri.
2. Pull request dan pengecekannya: bersama Dzaki.
3. Integrasi seluruh API: sendiri.
4. CI/CD: sendiri.
5. Video promosi: sendiri.
6. Membantu anggota lain menyelesaikan bagiannya: bersama Dzaki (terutama Dzaki, *shoutout to the most patient man on this team*).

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
**Link Figma:** https://www.figma.com/design/xoWZBK5aNBJkULwmxIkhpL/RePair-Mobile?m=auto&t=zjszmcAHWujcX56P-6

**Link APK:** https://github.com/Kel-2-PBP-C/RePair_mobile/releases/latest (unduh langsung: https://github.com/Kel-2-PBP-C/RePair_mobile/releases/latest/download/app-release.apk). APK dibangun dan dirilis otomatis oleh GitHub Actions setiap ada push ke `main`.

**Link Video:** https://youtu.be/Hl6I0fvBpt4 
