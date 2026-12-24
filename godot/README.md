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
- Huruf memakai huruf bawaan sistem (Barlow/Segoe UI, Impact, Consolas). Berkas huruf belum disertakan, jadi tampilannya bisa beda antar perangkat.
- Ruang 3D tidak punya cadangan Canvas; perlu OpenGL ES 3.
- Efek suara direkam dari sintesis `audio.js`, bukan disintesis saat main.

## Belum diperiksa

- Belum pernah dicoba di ponsel asli, jadi ukuran tombol, performa, dan area aman (poni) belum terbukti.
- Suara belum didengar telinga manusia.
- Kemajuan misi tidak disimpan (web juga tidak). Yang disimpan hanya pengaturan.

## Membuat APK

Komputer ini belum siap. Perlu:

1. Pasang export templates 4.7.2 (Editor → Manage Export Templates → Install from File).
2. Pasang JDK 17 dan Android SDK, lalu isi path keduanya di Editor Settings → Export → Android.
3. Project → Export → Add → Android.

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
