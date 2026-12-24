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
    },
    /* Ketelitian: lumbung musuh tepat di sebelah gudang pengungsi (nearSite). Meleset ke arah gudang memakan korban warga. */
    {
      id: 'lumbung', number: '05', title: 'Lumbung di Tepi Pengungsi', grid: 'D4', place: 'Lumbung amunisi di sebelah gudang pengungsi',
      target: [526, 330], mark: 'Lumbung amunisi', radius: 100, friendly: false, nerve: 1, crew: 4, crewWord: 'penjaga lumbung', crewPlace: 'lumbung amunisi',
      nearSite: 'Gudang', call: 'call5', order: 'order5',
      request: 'GODAM, tepat di lumbung. Gudang pengungsi tepat di sebelahnya',
      premise: 'Musuh menimbun amunisi di sebuah lumbung, persis di barat laut gudang pengungsi. Hanya Godam yang bisa menghabiskannya, tetapi peluru yang jatuh beberapa ratus meter ke arah gudang akan jatuh di atas orang-orang yang berlindung di sana. Hitung dengan teliti dan jangan terburu-buru. Laras yang panas menyebarkan tembakan.',
      accepts: {Godam: {keys: ['depotHit'], done: 'Lumbung amunisi telah dihancurkan', win: 'Godam meledakkan lumbung amunisi musuh. Apinya naik tinggi di atas Greyford.'}}
    },
    /* Waktu: limit (ms) sejak perintah diterima. Jarak terjauh turret dengan angin yang ikut membelokkan peluru. */
    {
      id: 'patroli', number: '06', title: 'Lampu Terakhir', grid: 'E4', place: 'Tepi hutan paling timur',
      target: [648, 296], mark: 'Regu patroli', radius: 110, friendly: true, nerve: 1, limit: 240000, call: 'call6', order: 'order6',
      request: 'LENTERA, tepat di atas regu. Waktu empat menit',
      premise: 'Regu patroli tersesat jauh di timur dan sebentar lagi masuk jalur musuh. Kirim Lentera tepat di atas mereka dengan isian penuh sebelum empat menit habis. Ini jarak terjauh turret, dan angin ikut membelokkan peluru.',
      timeUp: 'Empat menit habis. Regu patroli sudah masuk jalur musuh dan tidak terlihat lagi.',
      accepts: {Lentera: {keys: ['patrolLit'], done: 'Regu patroli menemukan jalan pulang', win: 'Lentera di atas tepi hutan timur memandu regu patroli pulang sebelum waktunya habis.'}}
    },
    /* Bertahap: setiap entri stages menimpa data dasar. Sasaran pertama selesai, perintah berikutnya masuk, persediaan peluru terbawa. */
    {
      id: 'jembatan', number: '07', title: 'Jembatan dan Penjaganya', grid: 'B3–C3', place: 'Sungai Kelabu dan sarang senapan di sisi utara',
      target: [330, 215], mark: 'Sarang senapan', radius: 100, friendly: false, shells: 8, call: 'call7', order: 'order7',
      request: 'Dua pekerjaan berurutan: sarang senapan, lalu jembatan',
      premise: 'Regu tandu harus menyeberangi Sungai Kelabu malam ini, tetapi sebuah sarang senapan menjaga ujung jembatan. Bungkam atau butakan sarang itu dahulu, lalu tutup jembatan dengan asap. Delapan peluru untuk dua pekerjaan.',
      accepts: {},
      stages: [
        {grid: 'C3', place: 'Sarang senapan, sisi utara jembatan', target: [330, 215], mark: 'Sarang senapan', radius: 100, friendly: false, nerve: 1,
          crew: 3, crewWord: 'awak senapan', crewPlace: 'sarang senapan', order: 'order7', request: 'GODAM atau TIRAI pada sarang senapan',
          accepts: {
            Godam: {keys: ['nestDown'], done: 'Sarang senapan dibungkam', win: 'Sarang senapan dibungkam.'},
            Tirai: {keys: ['nestBlind'], done: 'Sarang senapan dibutakan', win: 'Sarang senapan dibutakan.'}
          }},
        {grid: 'B3', place: 'Jembatan Sungai Kelabu', target: [278, 272], mark: 'Jembatan', radius: 120, friendly: true, nerve: 0, crew: 0,
          order: 'order7b', request: 'TIRAI, tepat di jembatan. Jangan Godam',
          accepts: {Tirai: {keys: ['bridgeDone'], done: 'Regu tandu telah menyeberang', win: 'Sarang senapan sudah lumpuh dan asap menutup jembatan. Regu tandu menyeberang dengan selamat.'}}}
      ]
    },
    /* Warga Dusun Tua mengungsi: dua pekerjaan tanpa peluru mematikan, dengan batas waktu untuk keduanya. */
    {
      id: 'evakuasi', number: '08', title: 'Dusun Tua Mengungsi', grid: 'A3–B3', place: 'Jalan keluar dan titik kumpul Dusun Tua',
      target: [160, 230], mark: 'Jalan keluar dusun', radius: 120, friendly: true, limit: 300000, call: 'call8', order: 'order8',
      request: 'Dua pekerjaan: TIRAI di jalan keluar dusun, lalu LENTERA di titik kumpul. Lima menit',
      premise: 'Warga Dusun Tua harus keluar malam ini lewat jalan utara, yang terlihat dari bukit musuh. Tutup jalannya dengan asap Tirai, lalu tandai titik kumpul mereka dengan Lentera. Lima menit untuk keduanya, dan ada orang di bawah sana: jangan Godam.',
      timeUp: 'Lima menit habis. Fajar mendekat dan sebagian warga masih di dusun. Mereka tidak bisa menunggu lagi.', timeUpKey: 'timeUp8', shells: 8,
      accepts: {},
      stages: [
        {grid: 'A3', place: 'Jalan keluar Dusun Tua', target: [160, 230], mark: 'Jalan keluar dusun', radius: 120, friendly: true, order: 'order8',
          request: 'TIRAI, tepat di jalan keluar dusun. Jangan Godam',
          accepts: {Tirai: {keys: ['smokeRoad'], done: 'Jalan keluar tertutup asap', win: 'Jalan keluar tertutup asap.'}}},
        {grid: 'B3', place: 'Titik kumpul di utara dusun', target: [250, 215], mark: 'Titik kumpul', radius: 120, friendly: true, order: 'order8b',
          request: 'LENTERA, tepat di titik kumpul. Jangan Godam',
          accepts: {Lentera: {keys: ['evacDone'], done: 'Warga tiba di titik kumpul', win: 'Asap menutup jalan dan Lentera memandu seluruh warga Dusun Tua ke titik kumpul.'}}}
      ]
    },
    /* Dua meriam berurutan; pengamat makin tegang di tahap kedua. */
    {
      id: 'kembar', number: '09', title: 'Dua Meriam di Lembah', grid: 'D2–E1', place: 'Punggung bukit tengah dan puncak bukit timur',
      target: [470, 150], mark: 'Meriam pertama', radius: 100, friendly: false, shells: 9, call: 'call9', order: 'order9',
      request: 'Dua meriam berurutan. Godam atau Tirai untuk masing-masing',
      premise: 'Dua meriam musuh menjaga lembah timur, satu di punggung bukit tengah dan satu di puncak bukit timur. Konvoi tidak akan lewat selama keduanya hidup. Habisi atau butakan satu per satu. Meriam kedua sudah tahu kamu di sini, dan laras yang panas menyebarkan tembakan.',
      accepts: {},
      stages: [
        {grid: 'D2', place: 'Punggung bukit tengah', target: [470, 150], mark: 'Meriam pertama', radius: 100, friendly: false, nerve: 0, crew: 5,
          crewWord: 'awak meriam', crewPlace: 'punggung bukit tengah', order: 'order9', request: 'GODAM atau TIRAI pada meriam pertama',
          accepts: {
            Godam: {keys: ['gunADown'], done: 'Meriam pertama hancur', win: 'Meriam pertama hancur.'},
            Tirai: {keys: ['gunABlind'], done: 'Meriam pertama dibutakan', win: 'Meriam pertama dibutakan.'}
          }},
        {grid: 'E1', place: 'Puncak bukit timur', target: [616, 110], mark: 'Meriam kedua', radius: 100, friendly: false, nerve: 1, crew: 6,
          crewWord: 'awak meriam', crewPlace: 'bukit timur', order: 'order9b', request: 'GODAM atau TIRAI pada meriam kedua',
          accepts: {
            Godam: {keys: ['gunBDown'], done: 'Kedua meriam dibungkam', win: 'Kedua meriam hancur. Lembah terbuka untuk konvoi.'},
            Tirai: {keys: ['gunBBlind'], done: 'Kedua meriam dibutakan', win: 'Asap membutakan kedua meriam. Lembah terbuka untuk konvoi.'}
          }}
      ]
    },
    /* Pengamat panik sejak awal: taksirannya tidak bisa dipegang, foto regu depan lebih bisa dipercaya. */
    {
      id: 'gemetar', number: '10', title: 'Pengamat yang Gemetar', grid: 'C2', place: 'Pos pengintai di lereng utara',
      target: [300, 150], mark: 'Pos pengintai', radius: 100, friendly: false, nerve: 2, crew: 2, crewWord: 'pengintai', crewPlace: 'pos pengintai',
      shells: 5, call: 'call10', order: 'order10',
      request: 'GODAM atau TIRAI pada pos pengintai. Pengamat baru dan panik',
      premise: 'Pengamat malam ini masih baru dan sudah panik: taksirannya bisa meleset jauh, bahkan terbalik arah. Foto regu depan lebih bisa dipercaya daripada suaranya. Hancurkan atau butakan pos pengintai di lereng utara. Lima peluru saja.',
      accepts: {
        Godam: {keys: ['postDown'], done: 'Pos pengintai hancur', win: 'Pos pengintai di lereng utara hancur.'},
        Tirai: {keys: ['postBlind'], done: 'Pos pengintai dibutakan', win: 'Asap membutakan pos pengintai di lereng utara.'}
      }
    }
  ];
  const api = {shells, missions, sites};
  if (typeof module === 'object' && module.exports) module.exports = api;
  else window.GreyfordMissions = api;
})();
