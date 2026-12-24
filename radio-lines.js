/* Naskah pengamat. Subtitle, log, dan suara (tools/make-voice.cjs) memakai sumber yang sama.
   Setiap entri: teks, laju bicara, nada. Setelah mengubah teks, buat ulang suaranya. */
(() => {
  'use strict';
  const lines = {
    call: ['Turret... turret, ini Greyford. Kalian dengar saya? Kami tertahan di jalan, dan dari sini semua cabang kelihatan sama.', '+2%', '-3Hz'],
    order: ['Oke, dengar baik-baik. Petak D empat, percabangan di dekat menara air. Kami butuh isyarat Lentera tepat di atasnya. Kabutnya tebal, jadi sabar ya. Begitu kelihatan, saya kabari.', '+4%', '-4Hz'],
    interim1: ['Sebentar... saya belum lihat apa-apa. Tahan dulu.', '-4%', '-5Hz'],
    interim2: ['Tunggu, tunggu. Mata saya masih mencari di kabut.', '+0%', '-4Hz'],
    interim3: ['Saya dengar luncurannya. Belum kelihatan jatuhnya.', '-2%', '-4Hz'],
    success1: ['Nah! Itu dia! Tepat di atas menara air! Truk pertama sudah belok. Ya ampun... terima kasih, operator.', '+8%', '+1Hz'],
    success2: ['Ya, ya, itu tempatnya! Sopir-sopir sudah melihatnya, konvoi mulai jalan. Kerja bagus, turret. Sungguh.', '+5%', '+0Hz'],
    near1: ['Hampir! Jatuhnya sudah dekat sekali.', '+6%', '-1Hz'],
    near2: ['Sedikit lagi, operator. Tinggal digeser.', '+2%', '-3Hz'],
    miss1: ['Oke, saya lihat jatuhnya, tapi bukan di situ.', '+0%', '-4Hz'],
    miss2: ['Kelihatan. Sayangnya, masih jauh dari sasaran.', '-2%', '-4Hz'],
    far1: ['Waduh... itu jauh sekali dari kami.', '-3%', '-5Hz'],
    wrongShell: ['Tapi itu bukan peluru yang kami minta. Baca lagi perintahnya, operator.', '+2%', '-3Hz'],
    ceasefire: ['Hentikan! Hentikan tembakan! Itu peluru tajam, jatuhnya dekat sekali dengan orang kami! Greyford, putus.', '+12%', '+3Hz'],
    photo: ['Kalau ragu dengan taksiran saya, minta foto ke regu depan. Tapi pelat fotonya cuma dua.', '+0%', '-4Hz'],
    call2: ['Turret, ini Greyford lagi. Regu tandu kami terjepit di tepi sungai. Jembatannya terbuka lebar, dan dari seberang ada yang mengawasi.', '+3%', '-3Hz'],
    order2: ['Dengar. Petak B tiga, jembatan di atas Sungai Kelabu. Kami butuh peluru asap, Tirai, tepat di jembatan itu. Jangan peluru tajam, orang kami ada di sana. Begitu asapnya naik, mereka menyeberang.', '+4%', '-4Hz'],
    smokeBridge: ['Asapnya naik, tepat di jembatan! Regu tandu sudah bergerak... mereka menyeberang. Bagus sekali, turret.', '+7%', '+0Hz'],
    call3: ['Turret, Greyford. Ada meriam musuh di bukit timur. Tiap kali truk kami bergerak, mereka menembak. Kami tidak bisa lewat.', '+3%', '-4Hz'],
    order3: ['Petak E satu, puncak bukit di hutan timur. Kalian punya dua pilihan. Hantam dengan Godam, peluru ledak, dan meriam itu selesai. Atau tutup dengan Tirai, asap, supaya mereka buta dan kami lolos. Terserah kalian, operator. Yang penting tepat.', '+3%', '-4Hz'],
    heHit: ['Kena! Tepat di sarang meriamnya! Mereka diam sekarang. Jalan terbuka, konvoi bergerak. Terima kasih, turret.', '+8%', '+1Hz'],
    smokeHill: ['Asapnya menutup puncak bukit! Mereka menembak buta. Konvoi lewat sekarang, tanpa satu korban pun. Kerja halus, operator.', '+6%', '+0Hz'],
    call5: ['Turret, ini Greyford. Kami menemukan timbunan amunisi musuh, dan letaknya persis di sebelah gudang pengungsi. Dengar baik-baik. Jangan sampai salah tembak.', '+0%', '-3Hz'],
    order5: ['Sasarannya sebuah lumbung, petak D empat, di barat laut gudang pengungsi. Hanya Godam yang bisa meledakkannya. Meleset ke arah gudang, dan orang-orang di sana yang menanggungnya. Hitung dengan teliti.', '+2%', '-3Hz'],
    depotHit: ['Meledak! Lumbungnya habis, apinya naik tinggi! Itu sasarannya, turret. Selesai.', '+8%', '+1Hz'],
    call6: ['Turret, Greyford. Regu patroli kami tersesat jauh di timur, di balik kabut. Sebentar lagi mereka masuk jalur musuh. Waktu kita empat menit.', '+6%', '-2Hz'],
    order6: ['Petak E empat, di tepi hutan paling timur. Itu jarak terjauhmu, pakai isian penuh. Tembakkan Lentera tepat di atas mereka supaya mereka tahu jalan pulang. Empat menit, turret. Setelah itu mereka terlambat.', '+5%', '-2Hz'],
    patrolLit: ['Lampunya kelihatan! Mereka melihatnya, mereka berbalik ke arah kita! Luar biasa, turret. Itu tembakan terjauh malam ini.', '+8%', '+1Hz'],
    timeUp: ['Waktunya habis, turret. Patroli sudah masuk jalur musuh. Tidak ada lagi yang bisa kita lakukan.', '-6%', '-5Hz'],
    call7: ['Turret, Greyford. Regu tandu harus menyeberangi Sungai Kelabu malam ini, tapi sebuah sarang senapan menjaga ujung jembatan. Dua pekerjaan, satu demi satu.', '+2%', '-3Hz'],
    order7: ['Pertama, sarang senapan di petak C tiga, di sisi utara jembatan. Godam akan membungkamnya, atau Tirai akan membutakannya. Pilihanmu. Setelah itu saya kabari lagi.', '+3%', '-3Hz'],
    nestDown: ['Sarang senapannya diam! Kena telak. Satu selesai.', '+8%', '+1Hz'],
    nestBlind: ['Asapnya menelan sarang senapan itu! Mereka menembak sembarangan. Satu selesai.', '+6%', '+0Hz'],
    order7b: ['Sekarang jembatannya, petak B tiga. Tirai tepat di atas jembatan supaya regu tandu bisa menyeberang. Awas, kawan kita ada di sana. Jangan pakai Godam.', '+3%', '-3Hz'],
    call8: ['Turret, Greyford. Warga Dusun Tua harus keluar malam ini, lewat jalan utara, dan dari bukit musuh jalannya kelihatan. Kami butuh dua hal darimu, dan waktu kita tidak banyak.', '+2%', '-3Hz'],
    order8: ['Pertama, Tirai di jalan keluar dusun, petak A tiga. Tutup jalannya dari pandangan musuh. Jangan pakai Godam, ada orang di bawah sana. Setelah itu saya kabari lagi.', '+3%', '-3Hz'],
    smokeRoad: ['Asapnya menutup jalan! Warga mulai bergerak, anak-anak digendong. Satu selesai.', '+6%', '+0Hz'],
    order8b: ['Sekarang titik kumpul mereka, petak B tiga, di utara dusun. Lentera tepat di atasnya supaya mereka tahu ke mana berjalan. Lima menit sejak awal, turret. Jangan terlambat.', '+4%', '-2Hz'],
    evacDone: ['Lampunya kelihatan! Mereka berjalan ke arahnya, semuanya. Dusun Tua kosong, tidak ada yang tertinggal. Terima kasih, turret.', '+7%', '+1Hz'],
    timeUp8: ['Waktunya habis, turret. Fajar sudah dekat dan sebagian warga masih di dusun. Kita tidak bisa menunggu lagi.', '-6%', '-5Hz'],
    call9: ['Turret, Greyford. Dua meriam musuh menjaga lembah timur, satu di depan, satu di belakang. Konvoi tidak akan lewat selama keduanya hidup. Kita habisi satu per satu.', '+2%', '-3Hz'],
    order9: ['Meriam pertama, petak D dua, di punggung bukit tengah. Godam untuk menghancurkannya, atau Tirai untuk membutakannya. Pilihanmu.', '+3%', '-3Hz'],
    gunADown: ['Kena! Meriam pertama hancur. Satu lagi.', '+8%', '+1Hz'],
    gunABlind: ['Asapnya menelan meriam pertama! Mereka buta. Satu lagi.', '+6%', '+0Hz'],
    order9b: ['Sekarang meriam kedua, petak E satu, di puncak bukit timur. Pilihannya sama, Godam atau Tirai. Hati-hati, mereka sudah tahu kita di sini.', '+3%', '-3Hz'],
    gunBDown: ['Kena! Kedua meriam diam! Lembahnya terbuka, konvoi bisa lewat. Dua-duanya, turret. Luar biasa.', '+8%', '+1Hz'],
    gunBBlind: ['Asap menutup meriam kedua! Keduanya buta sekarang. Lembahnya terbuka, konvoi bisa lewat. Kerja halus.', '+6%', '+0Hz'],
    call10: ['Turret... ini Greyford. Pengamat kita malam ini masih baru. Tangannya gemetar, suaranya juga. Jangan percaya semua yang dia bilang.', '-2%', '-4Hz'],
    order10: ['Ada pos pengintai musuh di petak C dua, di lereng utara. Godam akan menghabiskannya, atau Tirai akan membutakannya. Taksiran pengamat kasar malam ini. Kalau ada foto dari regu depan, percayai foto itu.', '+2%', '-3Hz'],
    postDown: ['Kena! Pos itu... hancur. Kena telak, turret. Maaf, tanganku masih gemetar.', '+8%', '+1Hz'],
    postBlind: ['Asapnya menutup pos itu! Mereka tidak bisa melihat apa-apa lagi. Maaf, saya hampir tidak percaya.', '+6%', '+0Hz'],
    bridgeDone: ['Asapnya naik, regu tandu menyeberang! Semuanya lewat. Dua pekerjaan selesai, turret. Kerja bagus.', '+7%', '+0Hz'],
    again1: ['Betulkan, lalu coba lagi. Kami masih di sini.', '+0%', '-4Hz'],
    again2: ['Pelan-pelan saja, tapi jangan terlalu lama.', '+0%', '-4Hz'],
    last: ['Operator... kami dengar kalian tinggal punya satu peluru. Hitung baik-baik.', '-5%', '-5Hz'],
    out: ['Itu peluru terakhir, ya? Baik... kami cari jalan lain. Greyford, selesai.', '-8%', '-6Hz'],
    // Pengamat yang tegang atau panik memberi tahu bahwa taksirannya kurang bisa dipegang.
    unsure1: ['Kabutnya tebal sekali. Saya tidak yakin angkanya.', '-2%', '-5Hz'],
    unsure2: ['Ini taksiran kasar, ya. Saya hampir tidak lihat apa-apa.', '-2%', '-5Hz'],
    panic1: ['Saya... saya tidak tahu lagi. Semua kelihatan sama di kabut ini!', '+12%', '+3Hz'],
    panic2: ['Tangan saya gemetar, operator. Ini tebakan saja!', '+12%', '+3Hz'],
    photoSent: ['Regu depan sudah memotret. Tandanya ada di petamu.', '+0%', '-4Hz'],
    // Laporan cuaca: angin berubah (disusun dari tiga potongan) dan kabut di tempat pengamat.
    windShift: ['Turret, angin berubah.', '+2%', '-4Hz'],
    windN: ['Sekarang dari utara.', '+2%', '-4Hz'],
    windS: ['Sekarang dari selatan.', '+2%', '-4Hz'],
    windE: ['Sekarang dari timur.', '+2%', '-4Hz'],
    windW: ['Sekarang dari barat.', '+2%', '-4Hz'],
    windWeak: ['Lemah.', '+0%', '-4Hz'],
    windStrong: ['Sedang. Hitung ulang bidikanmu.', '+0%', '-4Hz'],
    fogDense: ['Kabut makin pekat di sini. Saya hampir buta.', '-3%', '-5Hz'],
    fogClear: ['Kabutnya menipis. Sekarang saya bisa lihat lebih jelas.', '+3%', '-2Hz'],
    // Peluru ledak jatuh di tempat warga.
    civDusun: ['Turret! Itu jatuh di Dusun Tua! Masih ada warga di sana!', '+12%', '+2Hz'],
    civLadang: ['Itu rumah-rumah di ladang! Ada orang di dalamnya, turret!', '+12%', '+2Hz'],
    civGudang: ['Itu gudang! Pengungsi berlindung di dalamnya!', '+12%', '+2Hz'],
    civMenara: ['Kalian menghantam menara air! Ada orang di sekitarnya!', '+12%', '+2Hz'],
    // Misi kawal konvoi.
    call4: ['Turret, Greyford. Saya ikut konvoi medis sekarang. Empat truk, penuh orang luka. Kalian dengar?', '+3%', '-4Hz'],
    order4: ['Dengar baik-baik. Kami jalan ke timur lewat jalan utama, menuju pos medis. Kabutnya pekat, sopir tidak lihat apa-apa. Tembakkan Lentera ke jalan di depan kami, terus, jangan putus. Di dekat gudang, meriam di bukit timur bisa melihat kami. Tutup kami dengan Tirai di sana. Kabut ini tidak lama. Kami berangkat.', '+2%', '-4Hz'],
    cvLit: ['Terang! Jalannya kelihatan. Kami tancap gas.', '+8%', '+0Hz'],
    cvDark: ['Cahayanya habis. Gelap lagi, kami merayap. Kirim Lentera ke depan.', '+2%', '-5Hz'],
    cvAhead: ['Kami lihat cahaya di depan. Menuju ke sana.', '+3%', '-3Hz'],
    cvFar: ['Itu jatuh jauh dari jalan kami. Tidak membantu.', '+0%', '-5Hz'],
    cvZone: ['Kami masuk daerah terbuka! Meriam di bukit melihat kami. Tirai, sekarang!', '+12%', '+2Hz'],
    cvHit: ['Satu truk kena! Tutup kami, cepat!', '+14%', '+3Hz'],
    cvSmoke: ['Asap menutup pandangan mereka. Bagus. Kami lewat.', '+4%', '-2Hz'],
    cvGunDown: ['Meriam di bukit hancur. Tidak ada tembakan lagi.', '+3%', '-3Hz'],
    cvOwn: ['Hentikan! Itu jatuh di tengah konvoi! Kami kehilangan truk!', '+14%', '+3Hz'],
    cvBoom: ['Itu peluru ledak. Hati-hati, turret. Kami ada di jalan ini.', '+2%', '-4Hz'],
    cvHalf: ['Separuh jalan. Terus terangi.', '+3%', '-3Hz'],
    cvWin: ['Kami sampai di pos medis. Semua truk selamat. Terima kasih, turret.', '+4%', '-1Hz'],
    cvWinSome: ['Kami sampai di pos medis. Tidak semua ikut sampai. Tapi yang di sini hidup karena kalian.', '-3%', '-5Hz'],
    cvLost: ['Truk terakhir terbakar. Konvoi habis. Greyford... selesai.', '-8%', '-6Hz'],
    cvLate: ['Kabutnya terangkat. Mereka melihat kami semua. Terlambat, turret.', '-6%', '-6Hz']
  };
  const amounts = [[50,'lima puluh'],[100,'seratus'],[150,'seratus lima puluh'],[200,'dua ratus'],[300,'tiga ratus'],
    [400,'empat ratus'],[600,'enam ratus'],[800,'delapan ratus']];
  const axes = {
    short: words => 'Jatuhnya kependekan, ' + words + '.',
    long: words => 'Jatuhnya kejauhan, lewat ' + words + '.',
    left: words => 'Melenceng ke kiri, ' + words + '.',
    right: words => 'Melenceng ke kanan, ' + words + '.'
  };
  for (const [axis, sentence] of Object.entries(axes)) {
    for (const [value, words] of amounts) lines[axis + value] = [sentence('kira-kira ' + words + ' meter'), '+0%', '-4Hz'];
    lines[axis + 'Far'] = [sentence('lebih dari sembilan ratus meter'), '+0%', '-4Hz'];
  }

  const buckets = amounts.map(([value]) => value);
  /* Pengamat hanya bisa menaksir: dibulatkan ke anak tangga terdekat. */
  function fragment(axis, meters) {
    if (meters > 900) return axis + 'Far';
    return axis + buckets.reduce((best, v) => Math.abs(v - meters) < Math.abs(best - meters) ? v : best);
  }

  const api = {lines, fragment, text: keys => keys.map(key => lines[key][0]).join(' ')};
  if (typeof module === 'object' && module.exports) module.exports = api;
  else window.GreyfordRadio = api;
})();
