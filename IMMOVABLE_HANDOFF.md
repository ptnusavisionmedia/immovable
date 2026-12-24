# Immovable — serah terima sesi

**Checkpoint 9 Desember 2026 · v0.14 · stasiun pemuat, engkol manual, misi kawal konvoi, pengamat yang bisa salah, kabut dan cuaca, harga Godam, turret rewel.**

Folder: akar repo ini. Buka `index.html`, atau `node server.cjs` lalu `http://127.0.0.1:4173/`.

## Arah dari pengguna

Pertahankan desain dan suasana turret tertutup. Mekanik lebih mirip *Iron Nest*: memutar turret, mengatur elevasi, bisa meleset. Percakapan radio tidak boleh terdengar robotik.

## Putaran misi

Radio (1) → Peta (3): benang bidik, angin, tabel tembak → Panel (2): isyarat, isian, sungsang, roda azimut dan elevasi → tuas → laporan + foto lapangan → koreksi. Enam peluru per misi. Tiga misi dipilih dari "Pilih misi" di layar awal. Rincian di PRD §5 dan §10.

## Berkas

| Berkas | Tanggung jawab |
|---|---|
| `game.js` | Alur misi, stasiun, roda tangan, tuas, laporan |
| `missions.js` | Tiga misi dan tiga peluru (Lentera, Tirai, Godam) |
| `ballistics.js` | Tabel tembak, angin, titik jatuh |
| `radio-lines.js` | Naskah pengamat (sumber subtitle dan suara) |
| `audio.js`, `audio/*.mp3` | Klip radio berurutan, desis, motor turret, efek |
| `interior.js` | Interior 3D; grup bergerak: tuas, roda traverse, jarum elevasi |
| `tools/test.cjs` | Uji balistik dan kelengkapan suara |
| `tools/make-voice.cjs` | Membuat ulang suara (perlu edge-tts, ffmpeg, internet) |
| `backup-v0.2/` | Salinan versi sebelum perombakan |
| `backup-v0.4/` | Salinan js/html/css sebelum stasiun pemuat |
| `backup-v0.5/` | Salinan js/html/css sebelum engkol manual |
| `backup-v0.6/` | Salinan sebelum misi kawal konvoi |
| `backup-v0.7/` | Salinan sebelum pengamat yang bisa salah |
| `backup-v0.8/` | Salinan sebelum kabut dan cuaca |
| `backup-v0.9/` | Salinan sebelum harga Godam |
| `weather.js` | Aturan cuaca: gumpalan kabut hanyut, angin berubah (diuji di `tools/test.cjs`) |
| `convoy.js` | Aturan kawal konvoi (murni hitungan, diuji di `tools/test.cjs`) |

## Terbuka

Dengarkan suara dan atur laju/nada bila perlu; cek lisensi suara edge-tts sebelum distribusi; uji buka dari berkas, Canvas cadangan, kinerja laptop sasaran, lima pemain baru. Folder belum memakai git.

## Stasiun pemuat (v0.5)

- `game.js`: `mission.load = {tray, shell, charge, closed}`; `setLoad('shell',nama)` menaruh peluru di baki, `ram()`, `addBag()`, `breech()`, `unload()`; animasi lewat `runLoader(kind,durasi)` + `advanceLoader(dt)`; `syncLoader()` mengirim geseran ke `scene.setLoader()`. `loaded()` = sungsang tertutup, ada peluru, isian > 0. Pane: `loaderPane()`; `panelPane()` tinggal bidik dan tuas.
- `interior.js`: geometri pemuat di `bx=-4.2`; grup geser (`axis "slide"`, uniform `uShift`) bernama `shellLentera`, `shellTirai`, `shellGodam`, `bag`, `rammer`, `block`; pandangan kamera `loader`; area klik `loader`.
- Terbuka: radio, peta, dan panel bidik belum punya prosedur fisik bertahap; alur baru baru diuji pada misi 01.

## Engkol manual (v0.6)

- `game.js`: `crank = {az, el}` berisi `{dir, held, vel, backlog, source}`; `startCrank(axis,dir,source)`, `stopCrank(source)`; `driveTurret(dt)` menggerakkan `mission.act` langsung (laju `crankRate`, luncuran setelah dilepas, pembulatan 0,1° saat diam). `mission.cmd` hanya cermin `act`. `settled()` = tidak sedang bergerak.
- Masukan: tombol `[data-crank]` (tahan), A/D dan S/W di panel, tombol panah pada roda terfokus, seretan melingkar pada `.dial` (menambah `backlog`, dibatasi ±1,5°).
- Kandidat berikutnya dari pengguna: sumbu peluru, bersihkan kamar, radio manual.

## Kawal konvoi (v0.7)

- Arah produk: penjaga, bukan penghancur. Urutan fitur yang disetujui pengguna: konvoi (selesai) → pengamat bisa salah → kabut/cuaca → Godam pilihan moral → turret rewel → kampanye satu malam.
- `missions.js`: misi `konvoi` (`escort:true`) membawa semua angka: `route`, `zone`, `speed`, `light`, `smoke`, `hit`, `blast`, `deadline`, `shells`, `trucks`. `target` = meriam musuh.
- `convoy.js`: `create`, `step(state,def,dt,now)` → kejadian (`lit`, `dark`, `zone`, `hit`, `smoke`, `half`, `arrive`, `lost`), `land(state,def,shell,at,now)` → kejadian (`ahead`, `far`, `gunDown`, `own`, `ownLost`, `boom`) + catatan tembakan.
- `game.js`: `mission.convoy`, `mission.flights` (peluru di udara; fase tetap `order`), `escortTick`, `escortEvents` (kejadian → klip `cv*`; yang tidak darurat ditahan bila radio baru bicara < 5 dtk), `endEscort`, `convoyLayer`/`drawConvoy` (lapisan peta dan kartu konvoi diperbarui tiap 250 ms tanpa menggambar ulang pane), `mission.lossText` untuk judul dan cerita kalah.
- Klip baru: `call4`, `order4`, dan 15 klip `cv*`.
- Terbuka: main penuh 10 menit dengan angka asli, keseimbangan, dengarkan klip.

## Pengamat yang bisa salah (v0.8)

- `game.js`: `nerve()` → 0/1/2, `nerveSpread`, `nerveText`; `report()` memakai sebaran itu, bisa membuang satu arah (tegang) atau membalik satu arah (panik), dan menyisipkan klip `unsure1/2` atau `panic1/2`. `missions.js`: `nerve` = ketegangan awal.
- Foto: `mission.photos` (2), `shot.photo`, `askPhoto()`, `onSheet(shot)`; klip `photo` (naskah baru) dan `photoSent`. `mapPane()` hanya menandai × untuk tembakan berfoto, kecuali misi sudah selesai.
- Berikutnya menurut urutan pengguna: kabut dan cuaca sebagai musuh utama → Godam pilihan moral → turret rewel → kampanye satu malam.

## Kabut dan cuaca (v0.9)

- `weather.js`: `create(wind)`, `step(state,dt,now,pickWind)` → `['shift']`, `density(state,[x,y])` → 0 tipis / 1 tebal / 2 pekat.
- `game.js`: `mission.weather`; `mission.wind` selalu menunjuk angin terkini; `weatherTick` (umumkan angin/kabut saat radio sepi, perbarui `#fog-layer` dan `.weather-card` tiap 500 ms); `fogAt()` dipakai `nerve()`, `askPhoto()`, jeda laporan, dan `lightScale` untuk `convoyRules.land(..., scale)`.
- `convoy.js`: tiap cahaya/asap menyimpan `radius` sendiri.
- Klip baru: `windShift`, `windN/S/E/W`, `windWeak`, `windStrong`, `fogDense`, `fogClear`.
- Berikutnya menurut urutan pengguna: Godam pilihan moral → turret rewel → kampanye satu malam.

## Harga Godam (v0.10)

- `missions.js`: `sites` (nama, titik, radius, jumlah orang, klip) dan `crew` pada misi yang punya meriam musuh.
- `game.js`: `mission.toll = {civil, enemy, sites}`; `tally(shot)` dipanggil dari `resolve()` dan dari pendaratan di `escortTick`; `load.armed` + `arm()` (pen pengaman) menahan `ram()`; blok "HARGA MALAM INI" di ringkasan; lingkaran `.civ` di peta.
- Klip baru: `civDusun`, `civLadang`, `civGudang`, `civMenara`.
- Berikutnya menurut urutan pengguna: turret tua yang rewel → kampanye satu malam (harga Godam sebaiknya terbawa antarmisi di sana).

## Turret rewel (v0.11)

- Semua di `game.js`: `faultDefs` (jam → panel, breech → loader, lamp → radio), `MAX_FAULTS = 3`, `faultTick()`, `fix()`, `fixButton(station)`; keadaan di `mission.fault {active, hits, next, count, last}` dan `mission.rams`.
- Kait: `driveTurret` melewati sumbu az saat `jam`; `breech()` menolak saat `breech`; `#space.blackout` saat `lamp`; pendorong selip ada di cabang `anim.kind==='ram'` (12%, mulai dorongan kedua).
- Tombol stasiun mendapat kelas `alert`; baris tujuan menampilkan kerusakan. CSS: `.alert`, `.fault-fix`, `.blackout` di `style.css`.
- Teks kerusakan hanya kartu "Operator turret", tanpa klip suara.
- Uji di browser memaksa urutan lewat `Math.random` (0 → jam lalu breech; 0,99 → lamp). Cadangan versi sebelumnya: `backup-v0.10/`.
- Sisa dari daftar pembeda: (6) satu malam satu kampanye.

## Satu malam (v0.12)

- Semua di `game.js`: `NIGHT {stock, start, length, scale}`, `night` (null di mode misi tunggal), `newNight()`, `nightMs()`, `dawnLeft()`, `nightClock()`, `nextCall()`, `dawn()`, `bank()`.
- `newMission()` mengambil `shells` dari `night.stock`; `bank()` dipanggil saat ringkasan dibuka dan memindahkan peluru, waktu, dan korban ke `night` (sekali per misi, lewat `mission.banked`).
- Aksi: `night` (mulai atau ulangi malam), `dawn` (modal laporan fajar); `start` saat `night` aktif mengulang malam; `goHome()` mengosongkan `night`.
- Tombol menu utama ada di `index.html` (`data-action="night"`).
- Enam pembeda dari daftar sudah selesai semua. Cadangan versi sebelumnya: `backup-v0.11/`.

## Optimasi, laras panas, misi 05-07 (v0.13)

- `missions.js`: bidang baru `limit`+`timeUp` (batas waktu), `stages` (tiap entri menimpa data dasar; `stageDef(base,i)` di game.js; `mission.base` = data dasar, `mission.def` = tahap sekarang), `nearSite`, `crewWord`, `crewPlace`.
- Gunakan `mission.base` untuk identitas misi (indexOf, hasil malam), `mission.def` untuk sasaran dan peluru yang diterima.
- Laras panas: `mission.heat`, `heatSpread()`, `heatText()`; `ballistics.impact(shot, wind, random, spread)`.
- `interior.js`: `adapt(t)` mengatur `quality`; `audio.js`: `warm(key)` dan `warmAll(keys)`; `vercel.json` untuk cache.
- Malam: `NIGHT {stock:30, scale:8}`, semua misi dipakai.
- Klip baru dibuat dengan `node tools/make-voice.cjs <kunci>` (mengirim naskah ke layanan suara Microsoft; lisensi belum dicek).
- Cadangan versi sebelumnya ada di repo git; folder backup-v0.12 tidak dibuat.

## Misi 08-10 dan arah mobile (v0.14)

- Bidang baru `timeUpKey` (klip waktu habis per misi). `NIGHT {stock:40, scale:6}`.
- Pengguna ingin versi mobile dan menimbang Godot. Aturan murni (`ballistics.js`, `convoy.js`, `weather.js`, `missions.js`, `radio-lines.js`) bisa dipindah ke GDScript/JSON; alur dan UI (`game.js`, `index.html`, `style.css`), renderer (`interior.js`), dan efek suara (`audio.js`) harus dibuat ulang.

## Versi Godot

- `godot/` (masuk `.vercelignore`). Mulai dari `godot/README.md`. Sudah 10 misi dan satu malam, mengikuti web.
- Aturan di `scripts/game.gd` (nama fungsi mengikuti `game.js`), layar di `scripts/main.gd` dan `scripts/ui/`.
- Mengubah `missions.js`, `radio-lines.js`, `ballistics.js`, `interior.js`, atau `audio.js` berarti mengekspor ulang. Mengubah aturan di `game.js`, `convoy.js`, `weather.js`, atau `ballistics.js` berarti mengubah berkas GDScript pasangannya juga; `tests/test_rules.gd` menangkap selisih balistik, konvoi, dan cuaca.
- Belum dicoba di ponsel asli; APK butuh export templates, JDK 17, dan Android SDK.
