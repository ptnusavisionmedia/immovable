# Immovable · versi Godot (ponsel)

Godot 4.7, renderer Compatibility, layar mendatar. Isinya sama dengan versi web: 10 misi, kampanye satu malam, konvoi, cuaca bergerak, foto lapangan, turret rewel, dan sisa amunisi. Tata letaknya disesuaikan untuk sentuhan. Versi web di folder induk tidak berubah.

## Menjalankan

Buka `godot/project.godot` di Godot, lalu tekan F5. Klik mouse berlaku sebagai sentuhan.

## Kontrol

| Di ponsel | Di komputer |
|---|---|
| Geser layar untuk melihat sekeliling, ketuk benda 3D untuk mendekat | Sama dengan mouse |
| Bilah bawah: Radio, Panel, Peta, Pemuat, Log | Tombol 1-4 |
| Meja peta: seret benang, atau geser Arah dan Jarak | Sama |
| Panel: putar roda, atau tahan tombol Kiri/Kanan/Turun/Naik | A, D, S, W |
| Tuas tembak: ketuk, atau seret ke bawah | Sama |
| Tombol kembali Android: tutup dialog, mundur ke kursi, lalu jeda | Esc |

## Bedanya dengan web

- Stasiun tampil sebagai panel di sisi layar dengan bilah stasiun di bawah.
- Huruf memakai huruf bawaan sistem (Barlow/Segoe UI, Impact, Consolas). Di Android: Roboto, Roboto Condensed, dan Droid Sans Mono. Berkas huruf belum disertakan, jadi tampilannya bisa beda antar perangkat.
- Ruang 3D tidak punya cadangan Canvas; perlu OpenGL ES 3.
- Efek suara direkam dari sintesis `audio.js`, bukan disintesis saat main.

## Ruang turret

Bentuk dasar ruang berasal dari `interior.js`. Mesin, karat, dan suasananya hanya ada di versi Godot (`scripts/room_detail.gd`), jadi versi web tidak ikut berubah.

- Mengikuti permainan: roda gigi dan cincin putar (azimuth), dongkrak ulir (elevasi), batang peredam (tembakan), jarum tekanan (beban penggerak dan panas laras), jam misi, lampu indikator RDO/AZ/EL/SNG/SIAP/GGN, kerek amunisi (pemuat), alarm dan percikan (gangguan).
- Suasana: tiap lampu berkedip sendiri pada jeda acak, bohlam gantung berayun, dentuman artileri jauh menjatuhkan debu, derit logam, dan uap.
- "Kurangi gerak" di Pengaturan mematikan kedipan, ayunan, guncangan, dan dentuman jauh.

## Performa di ponsel

Diukur 25 Desember 2026 di Redmi Note 13 5G (APK debug, 2400×1080): semua stasiun 60 gambar per detik, sebelumnya 27–44. Layar awal dan jeda tidak digambar ulang selama diam. Setelah ruang turret ditambah mesin, hasilnya tetap 60 di semua stasiun, juga saat tembakan beruntun dengan alarm menyala. Yang menjaga angka itu:

- Partikel disembunyikan saat ruangan dibekukan; partikel yang tetap terlihat membuat layar jeda digambar terus.

- Lima lampu turret dihitung per titik, bukan per piksel. `tools/build_mesh.gd` memecah sisi yang lebih panjang dari `MAX_EDGE` supaya gradasinya tetap halus.
- Material padat digambar satu sisi (`cull_front`, karena urutan titik data web terbalik) dan tanpa `discard`. Kalau ekspor web menambah bidang padat bertekstur yang berlubang, masukkan ke daftar `see` supaya memakai material tembus.
- Di ponsel dibatasi 60 gambar per detik.

Belum diukur: panas dan baterai pada permainan panjang, APK rilis, dan ponsel lain.

## Belum diperiksa

- Di Redmi Note 13 5G (Android 15) APK debug terpasang dan jalan, dan tombol serta teks menghindari lubang kamera, sedangkan latar bilah, sampul, dan dialog tetap sampai tepi layar (`_apply_insets` di `main.gd`). Area aman diperiksa ulang tiap setengah detik supaya ikut pindah kalau ponsel dibalik. Baru layar awal yang dilihat di ponsel; tampilan dalam misi, panas, dan tombol kembali belum.
- Semua tombol dan penggeser sudah dibuat minimal 48 dp (`Kit.TOUCH`), diukur di komputer pada ukuran layar ponsel itu; di ponselnya baru layar awal yang dicek (tombol 131 px ≈ 48 dp). Belum dicoba dengan jempol saat bermain. Teks kecil (label bilah atas, judul kartu) belum dibesarkan.
- Suara belum didengar telinga manusia.
- Kemajuan misi tidak disimpan (web juga tidak). Yang disimpan hanya pengaturan.

## Membuat APK

Sekali saja per komputer:

1. Pasang export templates 4.7.2: Editor → Manage Export Templates → Install from File, pilih `.tpz`.
2. Ekstrak JDK 17 (Temurin, zip) ke `%LOCALAPPDATA%\Programs\Java\`.
3. Susun Android SDK di `%LOCALAPPDATA%\Android\Sdk\`:
   - `platform-tools\` dari zip platform-tools.
   - `cmdline-tools\latest\` dari zip command-line tools.
   - `build-tools\36.1.0\` lewat perintah di bawah (menyetujui lisensi Android SDK). Sintaks lama `sdkmanager "build-tools;36.1.0"` sekarang gagal dengan "Package not found".

```powershell
$env:JAVA_HOME = (Get-ChildItem "$env:LOCALAPPDATA\Programs\Java" -Directory)[0].FullName; & "$env:LOCALAPPDATA\Android\Sdk\cmdline-tools\latest\bin\android.exe" "--sdk=$env:LOCALAPPDATA\Android\Sdk" sdk install build-tools/36.1.0
```

4. Di Godot: Editor Settings → Export → Android, isi **Java SDK Path** dan **Android SDK Path**.

NDK, CMake, dan paket `platforms` tidak perlu karena tidak memakai Gradle. Preset "Android" sudah ada di `export_presets.cfg`. Keystore debug dibuat otomatis oleh Godot di `%APPDATA%\Godot\keystores\`, di luar repo. Jangan taruh keystore atau kata sandi di repo.

Membuat APK (hasilnya `godot/build/immovable-debug.apk`, tidak masuk git):

```powershell
godot --headless --path godot --export-debug Android build/immovable-debug.apk
```

## Memasang di ponsel

1. Di ponsel, aktifkan Opsi pengembang lalu **USB debugging**. Di Xiaomi/Redmi/POCO aktifkan juga **Instal via USB**.
2. Colok USB, lalu ketuk **Izinkan** saat ponsel bertanya soal debugging USB.
3. Pasang (atau salin APK ke ponsel dan buka dari pengelola berkas):

```powershell
& "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" install -r godot\build\immovable-debug.apk
```

Kalau `adb install` gagal dengan `INSTALL_FAILED_USER_RESTRICTED` (ponsel Xiaomi menolak pemasangan lewat USB walau sudah dicoba ulang), salin APK ke ponsel lalu pasang dari File Manager → Download:

```powershell
& "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" push godot\build\immovable-debug.apk /sdcard/Download/
```

Melihat log game saja, saat game sedang berjalan:

```powershell
$adb = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"; & $adb logcat "--pid=$(& $adb shell pidof com.example.immovable)"
```

Nama paket `com.example.immovable` hanya untuk uji coba. Ganti sebelum terbit di Play Store.

## Susunan

- `scripts/game.gd`: aturan permainan. Nama fungsinya mengikuti `game.js`.
- `scripts/ballistics.gd`, `convoy.gd`, `weather.gd`: salinan berkas web bernama sama.
- `scripts/main.gd` dan `scripts/ui/`: layar, panel stasiun, dan dialog.
- `scripts/turret_view.gd`: ruang 3D. `scripts/audio.gd`: radio dan efek.

## Memperbarui isi dari web

Misi, naskah, klip, dan ikon berasal dari berkas web. `scripts/content.gd`, `scripts/areas.gd`, dan `tests/web_cases.gd` dibuat otomatis, jangan diubah dengan tangan. Aturan di `game.gd`, `convoy.gd`, `weather.gd`, dan `ballistics.gd` ditulis tangan: kalau aturan web berubah, ubah juga di sini.

```powershell
node godot/tools/export-web-assets.cjs
```

Untuk mesh, atlas, peta, ikon, dan efek suara: biarkan perintah di atas berjalan, buka `http://localhost:4180` sampai muncul "Selesai", hentikan, lalu:

```powershell
godot --headless --path godot --script res://tools/build_mesh.gd
```

## Uji

```powershell
godot --headless --path godot --script res://tests/test_rules.gd
```

```powershell
godot --path godot --resolution 1280x720 --script res://tests/test_touch.gd
```

- `test_rules.gd`: balistik, konvoi, dan cuaca dicocokkan dengan angka dari web; semua misi dimenangkan; alur kalah, kerusakan, pemuat, dan satu malam.
- `test_touch.gd`: bermain lewat sentuhan tiruan (butuh jendela).
- `screens.gd -- <folder>`: memotret tiap layar (butuh jendela).

Suara radio dibuat dengan edge-tts. Lisensinya belum dicek; selesaikan sebelum terbit di Play Store.
