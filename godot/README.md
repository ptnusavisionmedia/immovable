# Immovable · prototipe Godot (ponsel)

Godot 4.7, renderer Compatibility, layar mendatar. Isinya **misi 01 "Lampu di Greyford"** yang bisa dimainkan dengan sentuhan. Versi web di folder induk tidak berubah.

## Menjalankan

Buka `godot/project.godot` di Godot, lalu tekan F5.

Cara main: **Radio** → terima panggilan. **Meja peta** → sentuh sasaran. **Pemuat** → pilih peluru, dorong, dua kantong mesiu, tutup sungsang. **Panel bidik** → putar roda sampai sama dengan catatan peta, lalu seret tuas ke kanan.

## Yang sudah ada

- Ruang turret 3D yang sama dengan web (mesh dan penerangan diambil dari `interior.js`).
- Balistik, angin, sebaran, panas laras, laporan pengamat, korban warga, menang dan kalah.
- Suara radio dan subtitle yang bisa ditutup.
- Tombol kembali Android dan area aman (poni).

## Belum ada

- Misi 02-10, kampanye satu malam, konvoi.
- Kabut yang bergerak (dianggap selalu tebal), foto lapangan, kerusakan turret.
- Efek suara meriam dan mesin (di web disintesis browser), menu utama, pengaturan, simpan permainan.
- Belum pernah dicoba di ponsel asli.

## Membuat APK

Komputer ini belum siap. Perlu:

1. Pasang export templates 4.7.2 (Editor → Manage Export Templates → Install from File).
2. Pasang JDK 17 dan Android SDK, lalu isi path keduanya di Editor Settings → Export → Android.
3. Project → Export → Add → Android.

## Memperbarui isi dari web

Misi, naskah, dan balistik punya satu sumber: berkas JavaScript di folder induk. `scripts/content.gd` dibuat otomatis, jangan diubah dengan tangan.

```powershell
node godot/tools/export-web-assets.cjs
```

Untuk mesh, atlas, dan peta: biarkan perintah di atas berjalan, buka `http://localhost:4180` sampai muncul "Selesai", hentikan, lalu:

```powershell
godot --headless --path godot --script res://tools/build_mesh.gd
```

## Uji

```powershell
godot --headless --path godot --script res://tests/test_prototype.gd
```

`test_prototype.gd` mencocokkan balistik dengan angka dari web dan memainkan alur menang dan kalah. `tests/test_touch.gd` memainkan misi lewat sentuhan tiruan dan `tests/screens.gd -- <folder>` memotret tiap layar; keduanya butuh jendela (tanpa `--headless`).

Suara radio dibuat dengan edge-tts. Lisensinya belum dicek; selesaikan sebelum terbit di Play Store.
