# Immovable

**Product Requirements Document · v0.14 · 24 Desember 2026**
**Status** Prototipe misi Greyford
**Produk** Game web 3D pemain tunggal · Bahasa Indonesia · Peramban desktop

## 1. Pengalaman yang dijanjikan

Pemain duduk di dalam turret howitzer superberat milik satuan Amerika Serikat fiktif pada masa Perang Dunia II. Ruangan itu tertutup, tanpa jendela. Pemain mengenal medan lewat suara seorang pengamat Sekutu, peta kertas, dan catatan yang ia buat sendiri. Setelah meriam berbunyi, pemain tahu bahwa ia sudah menembak. Hanya pengamat di luar yang bisa memberi tahu apa hasilnya.

Immovable ditujukan untuk pemain yang menikmati simulasi ruang kendali, teka-teki peta, dan cerita pendek lewat radio. Sebelum menembak, pemain ingin yakin dengan bacaannya. Sesudah menembak, ia harus memercayai orang lain. Keberhasilan prototipe bergantung pada apakah kedua momen itu menarik dimainkan berulang kali.

## 2. Batas prototipe

| Bagian | Keputusan untuk versi pertama |
|---|---|
| Sesi | Satu misi berdurasi sasaran 4–6 menit untuk pemain baru. Pemain boleh meluangkan waktu lebih lama untuk membaca. |
| Ruang bermain | Satu interior 3D dari posisi duduk. Pemain dapat menoleh dan mendekatkan pandangan ke tiga stasiun kerja. |
| Isi misi | Satu peta, satu pengamat, satu permintaan bantuan, dua tipe *shell* fiktif, tiga isian mesiu, dan 6 isyarat. |
| Perangkat | Desktop atau laptop dengan tetikus atau papan ketik. Seluruh misi dapat diselesaikan hanya dengan papan ketik atau dengan audio dimatikan. |
| Di luar lingkup | Medan perang 3D di luar turret, kamera proyektil, kampanye, multipemain, akun, dukungan sentuh, dan reproduksi balistik historis. |

## 3. Misi pertama · Lampu di Greyford

**Premis.** Pada malam berkabut, sebuah konvoi medis Sekutu tertahan di jalan. Pengamat meminta isyarat Lentera tepat di atas percabangan dekat menara air (petak D4). Greyford, petanya, angin, tabel tembak, dan perangkat turret merupakan fiksi. Misi selesai ketika pengamat mengonfirmasi isyarat di sasaran. Pemain membawa 6 isyarat; kalau habis, misi ditutup tanpa hasil.

| Momen | Yang dialami dan dilakukan pemain |
|---|---|
| Panggilan masuk | Radio berderak. Pemain menerima panggilan dan mendengar sasaran serta jenis isyarat. |
| Meja peta | Merentangkan benang dari turret ke titik bidik, menggesernya melawan angin, mencatat arah dan jarak, lalu membaca elevasi di tabel tembak (perlu interpolasi). |
| Panel | Memuat isyarat dan isian mesiu (1–3), menutup sungsang, memutar roda azimut dan elevasi. Meriam bergerak lambat (16°/detik azimut, 7°/detik elevasi) dan tuas terkunci selama bergerak. |
| Menembak | Tuas merah ditarik sampai mentok. Sungsang terbuka lagi dan harus diisi ulang. |
| Menunggu | Laporan sementara sekitar 4,6 detik, laporan akhir 9–12,5 detik (lebih lama untuk jarak jauh). |
| Koreksi | Bila meleset, pengamat menyebut kependekan/kejauhan dan kiri/kanan (dilihat searah laras) dengan taksiran 50–900 m. Pemain mengoreksi dan menembak lagi. |

## 4. Tiga stasiun kerja

| Stasiun | Interaksi wajib | Informasi yang harus terbaca |
|---|---|---|
| Radio · kiri | Terima panggilan, putar ulang, buka transkrip. | Perintah, laporan, catatan tembakan. |
| Panel · tengah | Muat isyarat dan isian, tutup sungsang, putar dua roda tangan, tarik tuas. | Catatan bidik, posisi meriam dan setelan, sisa isyarat, status tuas. |
| Peta · kanan | Seret benang bidik atau pakai penggeser arah dan jarak, catat bidikan. | Kartu angin, tabel tembak, arah tembakan sebelumnya dan laporannya. |

Tombol **1**, **2**, **3** memindahkan stasiun. Roda tangan terfokus: panah ½°, Page Up/Down 5°. **Enter** mengaktifkan pilihan, **Esc** kembali ke kursi atau jeda.

## 5. Aturan permainan

- **Balistik rekaan.** Jarak = jangkauan isian × sin(2 × elevasi). Jangkauan isian 1/2/3: 3.000/4.600/6.500 m. Elevasi 15–45°. Satu satuan gambar peta = 10 m.
- **Meleset.** Titik jatuh digeser angin (80 m lemah, 160 m sedang pada 4 km; arah acak tiap misi) dan sebaran acak ±28 m per sumbu. Kena bila dalam 110 m dari sasaran dengan isyarat Lentera.
- **Taksiran pengamat.** Selisih diberi galat ±10% lalu dibulatkan. Selisih di bawah 60 m pada satu sumbu tidak disebut.
- **Integritas konfirmasi.** Tidak ada tampilan yang memberi tahu hasil sebelum laporan akhir. Peta hanya menggambar arah tembakan pemain sendiri, bukan titik jatuh.
- **Jeda sesi.** Berpindah tab menjeda waktu, meriam, dan audio. Mulai ulang membersihkan seluruh catatan dan laporan tertunda.

## 6. Arah visual, audio, dan keterbacaan

Baja hijau zaitun, kertas gading, lampu ambar, ruang low-poly, keheningan sesudah dentuman. Roda traverse besar di dinding ikut berputar bersama meriam dan jarum pada busur elevasi ikut naik.

Suara pengamat memakai klip neural `id-ID-ArdiNeural` (edge-tts) yang diberi karakter radio dengan ffmpeg; desis kanal dan bunyi squelch ditambahkan saat bermain. Naskah ada di `radio-lines.js`; buat ulang dengan `node tools/make-voice.cjs`. Ketentuan lisensi suara perlu dicek sebelum game disebarkan. Subtitle, transkrip, kontrol volume, dan opsi kurangi getaran tetap ada.

## 7. Kriteria penerimaan

| Uji | Syarat lulus |
|---|---|
| Satu misi penuh | Dari layar mulai, pemain dapat menerima pesan, menandai peta, mengatur panel, menembak, mendengar konfirmasi, dan mencapai ringkasan. |
| Integritas konfirmasi | Pada percobaan benar maupun keliru, semua tampilan sebelum laporan akhir memberi informasi yang sama tentang hasil. Log dan peta baru boleh memuat hasil setelah pengamat menyampaikannya. |
| Pemulihan | Dengan sengaja memilih percabangan yang keliru menghasilkan petunjuk yang relevan. Pemain dapat mengganti pilihannya dan menang dalam sesi yang sama. |
| Input dan akses | Misi dapat dituntaskan dengan papan ketik saja. Pada uji terpisah dengan audio dimatikan, subtitle, transkrip, dan indikator visual menyampaikan seluruh perintah dan konfirmasi. |
| Ketahanan sesi | Klik tuas berulang, pindah stasiun, atau pindah tab saat menunggu tetap menghasilkan tepat satu laporan akhir per tembakan. Mulai ulang saat menunggu membatalkan laporan sesi lama. |
| Kinerja | Target awal minimal 30 FPS selama 95% waktu bermain pada 1280 × 720 di laptop uji bergrafis terintegrasi. Target transfer awal maksimal 10 MB terkompresi. Catat model laptop, peramban, dan hasil pengukuran saat pengujian. |

## 8. Keputusan setelah uji main

Uji dengan lima pemain baru tanpa arahan lisan dari pengembang. Sasaran awal adalah sedikitnya empat pemain menyelesaikan misi, dan sedikitnya empat dapat menjelaskan bahwa pengamatlah yang memastikan hasilnya. Periksa juga apakah pemain yang salah lokasi memahami petunjuk radio dan tahu apa yang ingin ia ubah.

Sesudah sesi, tanyakan, **“Apa yang Anda pikir sedang terjadi sesaat setelah menembak?”** Jawaban “saya menunggu pengamat melihat isyarat” menunjukkan bahwa adegannya terbaca. Jika dua pemain atau lebih mengira game macet, uji ulang waktu kabar sementara dan keterbacaan radio. Jika mereka mendengar laporan dengan jelas tetapi hanya merasa sedang menunggu penghitung waktu, revisi isi dan ritme percakapan sebelum menambah misi.

## 9. Riwayat dan verifikasi

Versi 0.1 dan 0.2 (roda ukur jalan dan sandi kedip) tersimpan di `backup-v0.2/`.

**Versi 0.3.** `node tools/test.cjs` memeriksa balistik untuk semua angin (bidikan benar selalu kena, isian 1 tidak sampai) dan kelengkapan klip. Di browser aplikasi pada 1280 × 720 lewat server lokal sudah diuji: meleset lalu koreksi sampai kena, seret roda azimut dan tuas 3D dengan tetikus, jeda saat menunggu, kalah setelah 6 isyarat, mulai ulang saat laporan tertunda, dan pemutaran klip radio. Tidak ada error JavaScript yang tercatat.

Belum diuji: pendengaran mutu suara oleh manusia, buka langsung dari berkas, Canvas cadangan, kinerja di laptop sasaran, papan ketik penuh dari awal sampai akhir, dan lima pemain baru.

## 10. Versi 0.4 · tiga misi, tiga peluru, panduan bidik, foto lapangan

Bagian ini menggantikan hal yang berbeda di §3–§5.

| Misi | Sasaran | Peluru yang menyelesaikan | Catatan |
|---|---|---|---|
| 01 Lampu di Greyford | D4, simpang menara air, ±3.970 m | Lentera | Ada kawan di sasaran |
| 02 Tirai di Jembatan | B3, jembatan, ±2.500 m (isian 1) | Tirai | Ada kawan di sasaran |
| 03 Meriam di Bukit Timur | E1, puncak bukit, ±6.220 m (isian 3) | Godam **atau** Tirai | Pilihan mematikan atau tidak; akhir cerita berbeda |

- **Peluru.** Lentera (cahaya) dan Tirai (asap) tidak mematikan; Godam (ledak) mematikan. Pita dihapus. Balistiknya sama untuk semua.
- **Peluru salah.** Tepat sasaran dengan peluru yang tidak diminta tidak menyelesaikan misi. Godam yang jatuh dalam 350 m dari sasaran berkawan langsung menggagalkan misi.
- **Panduan bidik.** Tabel tembak mengikuti jarak benang dan menandai dua baris pengapit; satu kalimat menyebut isian terkecil yang sampai. Dialog "Panduan bidik" menjelaskan lima langkah memakai catatan pemain, termasuk taksiran elevasi dan meter per derajat.
- **Foto lapangan.** Bersama laporan akhir, radio menampilkan foto potongan peta dengan titik jatuh sebenarnya, dan peta diberi tanda × bernomor. Sebelum laporan akhir tidak ada petunjuk hasil. Jatuh di luar lembar peta tidak difoto.
- **Suara.** Klip diberi distorsi, pita sempit, desis, dan kresek. Suara mentah tersimpan di `tools/voice-raw/`.

**Verifikasi 0.4.** `node tools/test.cjs` lulus untuk ketiga misi. Di browser aplikasi 1280 × 720: meleset lalu menang di misi 2 dengan foto dan tanda ×, lanjut ke misi 3 dan menang dengan Godam serta dengan Tirai, peluru salah di misi 1, dan Godam di misi 1 yang menghentikan misi. Tidak ada error JavaScript. Belum diuji: mutu suara oleh manusia, buka dari berkas, Canvas cadangan, papan ketik penuh, kinerja laptop sasaran, pemain baru.

## 11. Versi 0.5 · stasiun pemuat

Operator kini berpindah ke stasiun keempat, **Pemuat** (tombol 4), di sisi kiri turret. Pemuatan tidak lagi dipilih dari panel, tetapi dikerjakan bertahap dan terlihat di ruang 3D:

1. Angkat peluru (Lentera, Tirai, atau Godam) dari rak ke baki.
2. Dorong peluru ke kamar dengan pendorong.
3. Masukkan kantong mesiu satu per satu; jumlah kantong = isian (1–3).
4. Tutup blok sungsang.

Selama sungsang terbuka, isi kamar bisa dikeluarkan semua untuk diganti. Setelah menembak, sungsang tertutup dan kamar kosong, sehingga operator harus kembali ke pemuat, membuka sungsang, dan mengisi lagi. Panel bidik (2) kini hanya berisi roda azimut, roda elevasi, status muatan, dan tuas tembak.

Diuji di browser 1280×720 pada misi 01: muat, tukar peluru, tembak, lalu wajib isi ulang; tanpa galat konsol. Belum diuji: suara oleh telinga manusia, misi 02 dan 03 sampai menang dengan alur baru, Canvas cadangan, dan papan ketik saja. Radio, peta, dan panel bidik belum diberi prosedur fisik bertahap seperti pemuat.

## 12. Versi 0.6 · engkol manual

Azimut dan elevasi tidak lagi disetel dengan tombol ± lalu digerakkan motor. Meriam hanya bergerak selama operator memutar engkol di panel bidik:

- **Tahan** tombol engkol (atau A/D untuk azimut, S/W untuk elevasi; tombol panah bila roda terfokus): putaran mulai pelan lalu makin cepat (azimut sampai 14°/dtk, elevasi sampai 6°/dtk).
- **Ketuk**: geser 0,1°.
- **Seret roda** melingkar: meriam mengikuti, dibatasi laju engkol.
- Saat dilepas, massa turret masih meluncur sebentar, jadi operator bisa kelewatan dan harus mengoreksi dengan ketukan. Tuas terkunci sampai meriam diam.

Pembacaan "Setelan" dihapus; hanya ada posisi meriam, kini berketelitian 0,1°. Diuji di browser 1280×720: ketuk, tahan, lepas, batas elevasi, seret roda, tanpa galat konsol. Belum diuji: rasa kendali oleh pemain sungguhan dan suara.

## 13. Versi 0.7 · arah pembeda dan misi kawal konvoi

**Arah pembeda (keputusan pengguna, 6 Desember 2026):** turret Immovable adalah penjaga, bukan penghancur. Enam fitur disetujui, dikerjakan berurutan: (1) kawal konvoi real-time, (2) pengamat yang manusiawi dan bisa salah, (3) kabut dan cuaca sebagai musuh utama, (4) Godam sebagai pilihan moral, (5) turret tua yang rewel, (6) satu malam satu kampanye. Versi ini mengerjakan nomor 1.

**Misi 04 · Jalan ke Pos Medis.** Empat truk medis berjalan sendiri di jalan utama (3,4 km) selama misi; operator tidak dikunci menunggu laporan.

- Dalam gelap konvoi merayap 4 m/dtk; di bawah cahaya Lentera (radius 350 m, 90 detik) melaju 10 m/dtk.
- Dekat gudang (±900 m jalan) konvoi terlihat meriam musuh di bukit timur: tanpa perlindungan, satu truk hilang setelah 12 detik lalu tiap 22 detik. Perlindungan: Tirai di konvoi (radius 280 m, 90 detik), Tirai di meriam (dalam 220 m), atau Godam yang menghancurkan meriam (dalam 110 m).
- Godam dalam 300 m dari konvoi menghilangkan dua truk.
- Kabut terangkat 10 menit setelah perintah diterima: bila konvoi belum tiba, misi gagal. 12 peluru.
- Hasil dihitung dari truk yang selamat, bukan dari yang hancur.
- Peta menampilkan konvoi, rute, potongan jalan berbahaya, lingkaran cahaya dan asap, serta titik jatuh, diperbarui terus.

Diuji: simulasi aturan di `tools/test.cjs` (tanpa tembakan gagal; hanya cahaya kehilangan truk; cahaya + asap, asap di meriam, dan Godam di meriam menyelamatkan semua). Di browser 1280×720: tembakan Lentera sungguhan sampai konvoi "terang"; dengan kecepatan dipercepat: masuk daerah terbuka, truk kena, tiba dengan 3 truk, ringkasan; batas waktu kabut. Belum diuji: satu permainan penuh 10 menit dengan kecepatan asli oleh pemain, Tirai dan Godam lewat tembakan sungguhan di browser, keseimbangan angka, dan suara.

## 14. Versi 0.8 · pengamat yang bisa salah

Pengamat punya tiga keadaan yang menentukan seberapa bisa dipegang taksirannya:

| Keadaan | Salah taksir jarak | Tambahan |
|---|---|---|
| Tenang | ±10% | — |
| Tegang | ±25% | 25% kemungkinan hanya menyebut arah yang paling mencolok |
| Panik | ±45% | 30% kemungkinan satu arah terbalik |

- Misi 01–03: ketegangan = bawaan misi (misi 03 mulai tegang) + 1 setelah dua tembakan meleset + 1 saat peluru tinggal satu. Misi 04: panik saat ditembaki, tegang dalam gelap, tenang saat terang.
- Pengamat mengaku sendiri lewat radio ("saya tidak yakin angkanya", "ini tebakan saja"), dan stasiun radio menampilkan kartu PENGAMAT.
- Foto lapangan tidak lagi otomatis. Regu depan hanya punya **dua pelat foto per misi**; operator memintanya dari stasiun radio untuk tembakan terakhir. Tanda × di peta hanya muncul untuk tembakan yang difoto (semuanya dibuka setelah misi selesai). Tembakan di luar lembar peta tidak bisa difoto dan tidak memakai pelat.

Diuji di browser 1280×720 (misi 03): laporan tegang, minta foto, tanda di peta, naik ke panik, laporan panik yang terbalik arah; tanpa galat konsol. Belum diuji: rasa adilnya bagi pemain, suara klip baru, dan pengaruhnya pada misi 04 lewat permainan sungguhan.

## 15. Versi 0.9 · kabut dan cuaca sebagai musuh

- **Kabut hanyut.** Tiga gumpalan kabut pekat dan dua celah kabut bergerak di peta searah angin (8 m/dtk saat angin lemah, 14 m/dtk saat sedang) dan masuk lagi dari sisi datangnya angin. Di luar keduanya kabut "tebal" biasa. Peta menampilkannya terus: putih = pekat, lingkaran putus-putus = celah.
- **Akibat kabut di sasaran (atau di konvoi):**

| Kabut | Pengamat | Foto lapangan | Cahaya Lentera (misi 04) | Laporan |
|---|---|---|---|---|
| Tipis (celah) | satu tingkat lebih tenang | bisa | radius penuh | biasa |
| Tebal | biasa | bisa | 85% | +1,5 dtk |
| Pekat | satu tingkat lebih tegang | tidak bisa | 65% | +3 dtk |

- **Angin berubah.** Tiap 100–160 detik arah atau kekuatan angin berganti. Pengamat mengumumkannya lewat radio saat kanal sepi, kartu cuaca ikut berubah, dan arah hanyut kabut mengikuti.
- Pengamat juga melapor saat kabut di tempatnya menjadi pekat atau menipis.
- Operator bisa memilih menunggu celah kabut lewat di sasaran, dengan risiko angin keburu berubah.

Diuji: `tools/test.cjs` (kabut hanyut searah angin dan tetap di lembar, kerapatan 0–2, angin berubah 2–4 kali per 400 detik, cahaya menyempit). Di browser 1280×720 (misi 01): kabut di peta dan hanyutnya, pengumuman angin berubah, kartu cuaca, laporan kabut pekat, pengamat menjadi tegang lalu tenang lagi. Belum diuji di browser: larangan foto saat pekat, cahaya menyempit di misi 04, laporan "kabut menipis", suara klip baru, dan rasa adilnya.

## 16. Versi 0.10 · Godam sebagai pilihan moral

- **Tempat warga di peta** (lingkaran hijau): Dusun Tua, Dusun Ladang, Gudang (pengungsi), Menara air. Godam yang jatuh di dalam lingkarannya memakan korban warga; makin dekat ke pusat, makin banyak. Pengamat langsung berteriak lewat radio dan catatan tembakan menyebut tempatnya.
- **Awak musuh juga dihitung.** Menghancurkan meriam di bukit timur dengan Godam menewaskan 6 awaknya. Tirai menyelesaikan misi yang sama tanpa korban.
- **Pen pengaman.** Di stasiun pemuat, Godam tidak bisa didorong ke kamar sebelum operator menekan "Cabut pen pengaman": memilih peluru mematikan jadi keputusan yang disengaja.
- **Harga malam ini.** Ringkasan misi menampilkan warga tewas, awak musuh tewas, jumlah Godam, dan satu kalimat penutup yang bergantung pada hasilnya. Bila ada warga tewas, judulnya menjadi "Misi selesai, dengan harga".
- Korban warga tidak menggagalkan misi; aturan lama (Godam dekat kawan menghentikan tembakan di misi 01–02, memakan truk di misi 04) tetap berlaku.

Diuji: `tools/test.cjs` (tempat warga punya klip, ada di dalam peta, tidak menimpa sasaran yang bukan kawan). Di browser 1280×720 (misi 03): pen pengaman mengunci pendorong, Godam ke Dusun Tua (teriakan radio, catatan tembakan), Godam kena meriam, ringkasan "dengan harga" (3 warga, 6 awak, 3 Godam). Belum diuji di browser: Godam di tempat warga pada misi 04, tiga tempat warga lainnya, dan suara klip baru.

## 17. Versi 0.11 · turret tua yang rewel

Tujuan: turret terasa sebagai mesin tua yang dirawat dengan tangan, bukan alat yang selalu patuh. Kerusakan memaksa operator pindah stasiun di tengah misi.

- **Satu kerusakan pada satu waktu**, paling banyak 3 per misi. Yang pertama muncul 45–90 detik setelah panggilan diterima, berikutnya 70–130 detik setelah perbaikan. Jenis yang sama tidak muncul dua kali berturut-turut.
- **Engkol azimut macet.** Engkol azimut hanya berdentang, elevasi tetap jalan. Diperbaiki di panel bidik dengan 3 ketukan pada rumah gigi.
- **Sungsang nyangkut.** Tuas sungsang menolak dibuka atau ditutup. Diperbaiki di stasiun pemuat dengan 2 pukulan pada tuas.
- **Lampu padam.** Interior dan isi panel stasiun meredup. Diperbaiki di stasiun radio: cabut sekering putus, pasang cadangan.
- **Pendorong selip.** Mulai dorongan kedua dalam satu misi, peluang 12% peluru meluncur balik ke baki dan harus didorong lagi. Tidak memakai jatah 3 kerusakan.
- **Petunjuk.** Kartu teks "Operator turret · Kerusakan", baris tujuan misi menyebut kerusakan dan stasiunnya, dan tombol stasiun yang bersangkutan berkedip merah. Tombol perbaikan hanya muncul di stasiun itu.
- Kerusakan tidak menggagalkan misi secara langsung; yang hilang adalah waktu.

Verifikasi 9 Desember 2026: `node tools/test.cjs` lulus. Di browser 1280×720 pada misi 01: engkol macet (azimut diam, elevasi bergerak, 3 ketukan, azimut bergerak lagi), sungsang nyangkut (tutup ditolak, 2 pukulan, tutup berhasil), lampu padam (layar meredup, 2 langkah sekering, terang lagi), pendorong selip (peluru kembali ke baki, dorongan ulang berhasil). Urutan kerusakan dipaksa dengan mengganti `Math.random` saat uji.

Belum diverifikasi: kemunculan acak pada permainan biasa, kerusakan di tengah misi 04, suara efek, dan keseimbangan angka (jeda, jumlah, peluang selip adalah tebakan). Kerusakan belum punya klip suara atau gerak 3D sendiri.

## 18. Versi 0.12 · satu malam, satu kampanye

Tujuan: keempat misi menjadi satu malam yang utuh. Setiap peluru yang boros dan setiap menit yang hilang terasa di misi berikutnya.

- **Masuk** lewat tombol "Satu malam" di menu utama. Mode misi tunggal tetap ada dan tidak berubah.
- **Urutan tetap:** misi 01 sampai 04. Misi yang gagal tidak diulang; malam lanjut ke panggilan berikutnya.
- **Satu persediaan:** 20 peluru untuk seluruh malam (misi tunggal: 6 + 6 + 6 + 12). Sisa peluru terbawa ke misi berikutnya.
- **Jam berjalan** dari pukul 22.00, 12 kali lebih cepat dari waktu nyata, hanya selama misi berlangsung. Fajar pukul 05.00, yaitu 35 menit waktu main. Saat fajar, misi yang sedang berjalan gagal dan malam selesai.
- **Harga terbawa:** warga tewas, awak musuh tewas, dan jumlah Godam dijumlahkan sepanjang malam dan tampil di setiap ringkasan misi.
- **Malam berakhir** setelah misi 04, saat fajar, atau saat peluru habis. Laporan fajar menampilkan hasil tiap misi (selesai, gagal, tidak terjawab), harga malam itu, sisa peluru, jam, dan satu kalimat penutup.
- "Mulai ulang" dari menu jeda mengulang seluruh malam, bukan satu misi.

Verifikasi 9 Desember 2026: `node tools/test.cjs` lulus. Di browser 1280×720: satu malam penuh dari misi 01 sampai laporan fajar dengan peluru (20 → 19 → 18 → 17), jam, dan korban Godam terbawa antarmisi; misi 04 yang gagal tetap menutup malam dengan benar; fajar memotong misi dan membuka laporan; "Ulangi malam" kembali ke 20 peluru pukul 22.00. Uji memakai radius sasaran yang dibesarkan, batas kabut misi 04 yang dipendekkan, dan panjang malam yang dipendekkan sementara.

Belum diverifikasi: satu malam penuh dengan bidikan sungguhan pada kecepatan asli, akhir malam karena peluru habis, "Mulai ulang" dari menu jeda, dan keseimbangan (20 peluru dan 35 menit adalah tebakan). Catatan malam tidak disimpan; menutup halaman menghapusnya.

## 19. Versi 0.13 · optimasi, laras panas, dan tiga misi baru

**Optimasi**
- Resolusi render menyesuaikan diri: bila rata-rata bingkai berturut-turut di atas 27 ms, skala turun 0,15 sampai batas 0,6 (WebGL) atau 0,4 (Canvas); naik pelan bila lancar, tidak pernah ke tingkat yang pernah lambat.
- Klip radio dipanaskan: satu elemen Audio per klip, klip pesan diunduh sebelum diputar, seluruh naskah diunduh sedikit demi sedikit saat permainan diam. Tidak ada jeda unduh antar klip.
- `vercel.json` memberi cache satu hari untuk audio dan gambar.
- Kabut peta memakai satu filter kabur untuk semua gumpalan tebal, bukan satu per gumpalan. Padam lampu memakai lapisan gelap, bukan filter CSS pada kanvas 3D.

**Mekanik**
- **Laras panas.** Tiap tembakan menambah panas (isian 3 lebih banyak), turun pelan selama menunggu. Di atas ambang, sebaran peluru melebar (±28 m dingin, kira-kira ±40 m setelah tiga tembakan beruntun). Terbaca di panel bidik, baris LARAS.
- **Batas waktu** (`limit` di misi): hitung mundur di pojok bawah; habis berarti gagal dengan klip `timeUp`.
- **Misi bertahap** (`stages` di misi): sasaran pertama selesai, perintah berikutnya masuk di radio, peluru terbawa.
- **Dekat warga** (`nearSite`): sasaran musuh sengaja dekat tempat warga, sehingga selisih kecil memakan korban.

**Misi baru**
- 05 Lumbung di Tepi Pengungsi: Godam pada lumbung amunisi 226 m dari Gudang. Tembakan tepat tidak memakan korban; yang meleset sejauh batas kena memakan sekitar 4 warga.
- 06 Lampu Terakhir: Lentera di jarak terjauh (±5,8 km) dalam 4 menit, angin ikut membelokkan.
- 07 Jembatan dan Penjaganya: dua tahap, sarang senapan (Godam atau Tirai) lalu jembatan (Tirai; Godam dekat jembatan menggagalkan), 8 peluru.
- Satu malam kini memuat ketujuh misi: 30 peluru, jam 22.00 sampai 05.00 berjalan 8 kali lebih cepat (sekitar 52 menit waktu main).

Verifikasi 19 Desember 2026: `node tools/test.cjs` lulus (jangkauan tiap tahap, angin, sebaran laras panas, taruhan misi lumbung, klip). Di browser 1280×720: daftar tujuh misi, misi 07 dari tahap 1 (Tirai) ke tahap 2 sampai ringkasan menang, misi 06 hitung mundur dan kalah saat waktu habis, misi 05 menang dengan awak lumbung tercatat, laras berubah dari dingin ke hangat setelah tembakan.

Belum diverifikasi: kecepatan bingkai nyata (panel browser di sesi ini hanya jalan sekitar 1–4 bingkai per detik, jadi adaptasi resolusi hanya terbukti bekerja, bukan seberapa banyak ia membantu di PC lemah), satu malam penuh dengan ketujuh misi, misi 05 dengan bidikan sungguhan (diuji dengan sasaran yang diselaraskan ke bidikan), misi 06 selesai menang, misi 07 dengan Godam di tahap 1, suara klip baru, dan keseimbangan angka (batas 4 menit, 8 peluru, laju panas).

## 20. Versi 0.14 · misi 08-10

- **08 Dusun Tua Mengungsi.** Dua tahap tanpa peluru mematikan: Tirai di jalan keluar, lalu Lentera di titik kumpul. Batas 5 menit untuk keduanya, 8 peluru.
- **09 Dua Meriam di Lembah.** Dua meriam berurutan, masing-masing Godam atau Tirai, 9 peluru.
- **10 Pengamat yang Gemetar.** Pengamat panik sejak awal, 5 peluru, satu pos pengintai.
- Satu malam memuat kesepuluh misi: 40 peluru, jam berjalan 6 kali lebih cepat (sekitar 70 menit waktu main).

Verifikasi 24 Desember 2026: `node tools/test.cjs` lulus. Di browser misi 08 dan 09 dimainkan dari tahap 1 sampai ringkasan menang, misi 10 sampai menang. Sasaran diselaraskan ke arah laras di halaman uji, jadi ketelitian bidikan, batas waktu 5 menit, dan keseimbangan belum teruji. Suara klip baru belum didengar.

Temuan ponsel: di layar 844x390 panel stasiun tumpang tindih dengan kartu radio, tuas tembak berada di bawah lipatan, dan tombol stasiun terpotong. Versi web belum siap untuk ponsel.

## 21. Versi Godot (ponsel)

Folder `godot/`, Godot 4.7: seluruh isi versi web (10 misi, satu malam, konvoi, cuaca, foto lapangan, kerusakan turret) dengan kontrol sentuh. Ruang 3D, naskah, klip suara, ikon, dan angka acuan uji diambil dari berkas web (`godot/tools/export-web-assets.cjs`); aturan permainan ditulis ulang dalam GDScript. Cakupan dan bedanya dengan web ada di `godot/README.md`.

Verifikasi 24 Desember 2026: uji aturan (balistik, konvoi, dan cuaca sama dengan web; semua misi bisa dimenangkan) dan permainan lewat sentuhan tiruan lulus; tampilan dipotret di 1280x720 dan 19,5:9. Belum dicoba di ponsel asli, belum ada APK, suara belum didengar.
