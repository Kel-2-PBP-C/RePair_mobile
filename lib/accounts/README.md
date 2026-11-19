# Modul Login/Register dan Profil & Settings

PIC: Noe Andrew JM. Silalahi

Modul awal ini menyediakan halaman mobile dan alur akun yang dapat dicoba secara lokal. Akses melalui tombol **Akun** pada halaman utama aplikasi. Route `/accounts` terdaftar di `lib/main.dart`; widget masuk modul adalah `AccountsModule`.

## Struktur

```text
accounts/
  accounts_module.dart          # Perpindahan halaman dan sesi modul
  models/account_profile.dart  # Data profil pengguna
  services/demo_account_store.dart
  screens/
    landing_page.dart
    login_page.dart
    register_page.dart
    profile_form_page.dart     # Lengkapi Profil dan Edit Profil
    settings_page.dart
  widgets/account_page_layout.dart
```

## Mencoba modul

Dari folder `RePair_mobile`, jalankan:

```sh
flutter pub get
flutter run
```

1. Tekan **Akun**, lalu **Register**.
2. Isi username, email, password minimal 8 karakter, dan konfirmasi password.
3. Login menggunakan akun yang baru dibuat.
4. Lengkapi nama, domisili, dan kontak media sosial, lalu tekan **Simpan Profil**.
5. Di **Profil & Settings**, gunakan **Edit Profil** untuk memperbarui data.
6. Tekan **Logout** untuk mengakhiri sesi. Akun demo yang sama masih dapat dipakai untuk login kembali selama aplikasi tetap berjalan.

Formulir memvalidasi isian wajib, format email, dan konfirmasi password. Store menolak username duplikat serta kredensial login yang salah. Tombol Back atau Batal saat mengisi profil kembali ke Settings tanpa menyimpan perubahan. Profil yang belum lengkap ditandai dengan nilai **Belum diisi**.

## Status integrasi

`DemoAccountStore` menyimpan akun, kredensial, dan profil hanya dalam memori untuk mencoba tampilan. Data hilang ketika aplikasi dihentikan atau di-*hot restart*. Ini belum merupakan autentikasi backend dan tidak boleh dipakai sebagai penyimpanan akun produksi.

Endpoint `/accounts/loginapp`, `/accounts/registerapp`, `/accounts/logoutapp`, dan `/accounts/profileapp` pada README utama masih merupakan rancangan. Integrasi berikutnya memerlukan alamat backend, kontrak request/response, dan mekanisme sesi/CSRF yang sesuai dengan backend. Google OAuth dan pencarian wilayah juga belum dihubungkan.

Folder `lib/shared/` tidak diubah. Tombol **Akun** dibuat pada app shell di `lib/main.dart`, sementara kartu **Profile** milik navigasi bersama menunggu integrasi oleh pengelola folder tersebut.

## Verifikasi

```sh
flutter analyze
flutter test
```

Tes memeriksa validasi dan pemisahan data akun, perubahan profil, alur layar, serta perilaku navigasi setelah logout.
