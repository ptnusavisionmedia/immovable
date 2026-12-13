/* Daftar misi dan peluru Greyford. Semua nama, tempat, dan angka adalah rekaan. */
(() => {
  'use strict';
  const shells = {
    Lentera: {kind: 'cahaya', lethal: false, effect: 'Cahaya yang menggantung di udara sebagai tanda. Tidak mematikan.'},
    Tirai: {kind: 'asap', lethal: false, effect: 'Awan asap tebal yang menutup pandangan. Tidak mematikan.'},
    Godam: {kind: 'ledak', lethal: true, effect: 'Peluru ledak untuk menghancurkan sasaran. Mematikan: setiap korban dicatat di laporan akhir.'}
  };
  /* Tempat warga di peta. Godam yang jatuh dalam `radius` meter memakan korban, makin dekat makin banyak. */
  const sites = [
    {name: 'Dusun Tua', at: [150, 239], radius: 250, people: 9, clip: 'civDusun'},
    {name: 'Dusun Ladang', at: [365, 270], radius: 200, people: 6, clip: 'civLadang'},
    {name: 'Gudang', at: [542, 346], radius: 180, people: 12, clip: 'civGudang'},
    {name: 'Menara air', at: [474, 297], radius: 150, people: 3, clip: 'civMenara'}
  ];
  /* crew: awak meriam musuh yang tewas bila meriamnya dihancurkan Godam.
     nerve: ketegangan awal pengamat (0 tenang, 1 tegang); makin tegang, makin kasar taksirannya.
     target: koordinat peta. friendly: ada kawan di sasaran, jadi Godam di dekatnya menggagalkan misi.
     accepts: peluru yang menyelesaikan misi, dengan klip sukses dan teks ringkasan. */
  const missions = [
    {
      id: 'lampu', number: '01', title: 'Lampu di Greyford', grid: 'D4', place: 'Percabangan dekat menara air',
      target: [461, 314], mark: null, radius: 110, friendly: true, call: 'call', order: 'order',
      request: 'Peluru LENTERA, tepat di atas simpang',
      premise: 'Konvoi medis Sekutu terhenti di percabangan Greyford. Kirim cahaya Lentera tepat ke atas simpang dekat menara air supaya para sopir tahu jalan yang terbuka.',
      accepts: {Lentera: {keys: ['success1', 'success2'], done: 'Konvoi telah melewati Greyford', win: 'Konvoi medis telah mengambil jalur di dekat menara air.'}}
    },
    {
      id: 'tirai', number: '02', title: 'Tirai di Jembatan', grid: 'B3', place: 'Jembatan Sungai Kelabu',
      target: [278, 272], mark: 'Jembatan', radius: 120, friendly: true, call: 'call2', order: 'order2',
      request: 'Peluru TIRAI (asap), tepat di jembatan',
      premise: 'Regu tandu terjepit di tepi Sungai Kelabu dan jembatannya diawasi dari seberang. Tutup jembatan dengan asap Tirai supaya mereka bisa menyeberang. Ada kawan di sasaran.',
      accepts: {Tirai: {keys: ['smokeBridge'], done: 'Regu tandu telah menyeberang', win: 'Asap menutup jembatan dan regu tandu menyeberang dengan selamat.'}}
    },
    {
      id: 'meriam', number: '03', title: 'Meriam di Bukit Timur', grid: 'E1', place: 'Puncak bukit di hutan timur',
      target: [616, 110], mark: 'Meriam musuh', radius: 100, friendly: false, nerve: 1, crew: 6, call: 'call3', order: 'order3',
      request: 'GODAM (ledak) atau TIRAI (asap). Pilihan operator',
      premise: 'Sebuah meriam musuh di bukit timur menembaki setiap truk yang bergerak. Hancurkan dengan Godam, atau butakan dengan asap Tirai supaya konvoi lolos. Pilihannya di tangan operator.',
      accepts: {
        Godam: {keys: ['heHit'], done: 'Meriam musuh telah dibungkam', win: 'Peluru ledak menghancurkan meriam di bukit timur. Jalan konvoi terbuka.'},
        Tirai: {keys: ['smokeHill'], done: 'Konvoi lolos di balik asap', win: 'Asap membutakan meriam di bukit timur. Konvoi lewat tanpa satu korban pun.'}
      }
    },
    /* Kawal konvoi: tidak ada satu sasaran. Konvoi berjalan di `route`; aturan lengkapnya di convoy.js.
       target = meriam musuh yang mengawasi potongan jalan `zone` (meter dari awal rute). */
    {
      id: 'konvoi', number: '04', title: 'Jalan ke Pos Medis', grid: 'C3–E4', place: 'Jalan utama ke pos medis timur',
      target: [616, 110], mark: 'Meriam musuh', radius: 100, friendly: false, call: 'call4', order: 'order4',
      request: 'LENTERA di jalan depan konvoi. TIRAI saat lewat dekat gudang',
      premise: 'Empat truk medis berangkat ke pos medis di timur dan terus bergerak selama misi. Di dalam gelap mereka hanya bisa merayap, jadi tembakkan Lentera ke jalan sedikit di depan mereka (sekitar 300 m), berulang-ulang. Di dekat gudang, meriam musuh di bukit timur melihat jalan: tutup konvoi dengan Tirai, butakan meriamnya, atau hancurkan dengan Godam. Kabut terangkat dalam 10 menit; setelah itu seluruh jalan terlihat musuh.',
      accepts: {}, escort: true, crew: 6, shells: 12, trucks: 4, deadline: 600000,
      route: [[352, 284], [370.5, 289.6], [388.3, 293.3], [405.8, 296.4], [423.4, 300], [441.7, 305.5], [461, 314], [471.2, 317.8],
        [481.7, 322.1], [492.5, 327.1], [503.7, 332.9], [515.2, 339.5], [527, 347], [539.5, 355.3], [552.9, 363.6], [566.9, 371.1],
        [581.1, 377.1], [595.2, 380.6], [609, 381], [623.1, 378.4], [638, 374.2], [653.1, 369.4], [668, 364.8]],
      zone: [1874, 2778], lead: 350,
      speed: {lit: 10, dark: 4},                       // meter per detik
      light: {radius: 350, seconds: 90},
      smoke: {radius: 280, blind: 220, seconds: 90},   // blind: asap sedekat ini dari meriam membutakannya
      hit: {first: 12, every: 22},                     // detik terbuka sampai truk pertama kena, lalu jedanya
      blast: {friendly: 300, gun: 110}
    }
  ];
  const api = {shells, missions, sites};
  if (typeof module === 'object' && module.exports) module.exports = api;
  else window.GreyfordMissions = api;
})();
