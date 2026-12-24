# Dibuat oleh tools/export-web-assets.cjs. Jangan diubah dengan tangan.
class_name Content
extends RefCounted

const MISSIONS := [
	{
		"id": "lampu",
		"number": "01",
		"title": "Lampu di Greyford",
		"grid": "D4",
		"place": "Percabangan dekat menara air",
		"target": [
			461,
			314
		],
		"mark": null,
		"radius": 110,
		"friendly": true,
		"call": "call",
		"order": "order",
		"request": "Peluru LENTERA, tepat di atas simpang",
		"premise": "Konvoi medis Sekutu terhenti di percabangan Greyford. Kirim cahaya Lentera tepat ke atas simpang dekat menara air supaya para sopir tahu jalan yang terbuka.",
		"accepts": {
			"Lentera": {
				"keys": [
					"success1",
					"success2"
				],
				"done": "Konvoi telah melewati Greyford",
				"win": "Konvoi medis telah mengambil jalur di dekat menara air."
			}
		}
	},
	{
		"id": "tirai",
		"number": "02",
		"title": "Tirai di Jembatan",
		"grid": "B3",
		"place": "Jembatan Sungai Kelabu",
		"target": [
			278,
			272
		],
		"mark": "Jembatan",
		"radius": 120,
		"friendly": true,
		"call": "call2",
		"order": "order2",
		"request": "Peluru TIRAI (asap), tepat di jembatan",
		"premise": "Regu tandu terjepit di tepi Sungai Kelabu dan jembatannya diawasi dari seberang. Tutup jembatan dengan asap Tirai supaya mereka bisa menyeberang. Ada kawan di sasaran.",
		"accepts": {
			"Tirai": {
				"keys": [
					"smokeBridge"
				],
				"done": "Regu tandu telah menyeberang",
				"win": "Asap menutup jembatan dan regu tandu menyeberang dengan selamat."
			}
		}
	},
	{
		"id": "meriam",
		"number": "03",
		"title": "Meriam di Bukit Timur",
		"grid": "E1",
		"place": "Puncak bukit di hutan timur",
		"target": [
			616,
			110
		],
		"mark": "Meriam musuh",
		"radius": 100,
		"friendly": false,
		"nerve": 1,
		"crew": 6,
		"call": "call3",
		"order": "order3",
		"request": "GODAM (ledak) atau TIRAI (asap). Pilihan operator",
		"premise": "Sebuah meriam musuh di bukit timur menembaki setiap truk yang bergerak. Hancurkan dengan Godam, atau butakan dengan asap Tirai supaya konvoi lolos. Pilihannya di tangan operator.",
		"accepts": {
			"Godam": {
				"keys": [
					"heHit"
				],
				"done": "Meriam musuh telah dibungkam",
				"win": "Peluru ledak menghancurkan meriam di bukit timur. Jalan konvoi terbuka."
			},
			"Tirai": {
				"keys": [
					"smokeHill"
				],
				"done": "Konvoi lolos di balik asap",
				"win": "Asap membutakan meriam di bukit timur. Konvoi lewat tanpa satu korban pun."
			}
		}
	},
	{
		"id": "konvoi",
		"number": "04",
		"title": "Jalan ke Pos Medis",
		"grid": "C3–E4",
		"place": "Jalan utama ke pos medis timur",
		"target": [
			616,
			110
		],
		"mark": "Meriam musuh",
		"radius": 100,
		"friendly": false,
		"call": "call4",
		"order": "order4",
		"request": "LENTERA di jalan depan konvoi. TIRAI saat lewat dekat gudang",
		"premise": "Empat truk medis berangkat ke pos medis di timur dan terus bergerak selama misi. Di dalam gelap mereka hanya bisa merayap, jadi tembakkan Lentera ke jalan sedikit di depan mereka (sekitar 300 m), berulang-ulang. Di dekat gudang, meriam musuh di bukit timur melihat jalan: tutup konvoi dengan Tirai, butakan meriamnya, atau hancurkan dengan Godam. Kabut terangkat dalam 10 menit; setelah itu seluruh jalan terlihat musuh.",
		"accepts": {},
		"escort": true,
		"crew": 6,
		"shells": 12,
		"trucks": 4,
		"deadline": 600000,
		"route": [
			[
				352,
				284
			],
			[
				370.5,
				289.6
			],
			[
				388.3,
				293.3
			],
			[
				405.8,
				296.4
			],
			[
				423.4,
				300
			],
			[
				441.7,
				305.5
			],
			[
				461,
				314
			],
			[
				471.2,
				317.8
			],
			[
				481.7,
				322.1
			],
			[
				492.5,
				327.1
			],
			[
				503.7,
				332.9
			],
			[
				515.2,
				339.5
			],
			[
				527,
				347
			],
			[
				539.5,
				355.3
			],
			[
				552.9,
				363.6
			],
			[
				566.9,
				371.1
			],
			[
				581.1,
				377.1
			],
			[
				595.2,
				380.6
			],
			[
				609,
				381
			],
			[
				623.1,
				378.4
			],
			[
				638,
				374.2
			],
			[
				653.1,
				369.4
			],
			[
				668,
				364.8
			]
		],
		"zone": [
			1874,
			2778
		],
		"lead": 350,
		"speed": {
			"lit": 10,
			"dark": 4
		},
		"light": {
			"radius": 350,
			"seconds": 90
		},
		"smoke": {
			"radius": 280,
			"blind": 220,
			"seconds": 90
		},
		"hit": {
			"first": 12,
			"every": 22
		},
		"blast": {
			"friendly": 300,
			"gun": 110
		}
	},
	{
		"id": "lumbung",
		"number": "05",
		"title": "Lumbung di Tepi Pengungsi",
		"grid": "D4",
		"place": "Lumbung amunisi di sebelah gudang pengungsi",
		"target": [
			526,
			330
		],
		"mark": "Lumbung amunisi",
		"radius": 100,
		"friendly": false,
		"nerve": 1,
		"crew": 4,
		"crewWord": "penjaga lumbung",
		"crewPlace": "lumbung amunisi",
		"nearSite": "Gudang",
		"call": "call5",
		"order": "order5",
		"request": "GODAM, tepat di lumbung. Gudang pengungsi tepat di sebelahnya",
		"premise": "Musuh menimbun amunisi di sebuah lumbung, persis di barat laut gudang pengungsi. Hanya Godam yang bisa menghabiskannya, tetapi peluru yang jatuh beberapa ratus meter ke arah gudang akan jatuh di atas orang-orang yang berlindung di sana. Hitung dengan teliti dan jangan terburu-buru. Laras yang panas menyebarkan tembakan.",
		"accepts": {
			"Godam": {
				"keys": [
					"depotHit"
				],
				"done": "Lumbung amunisi telah dihancurkan",
				"win": "Godam meledakkan lumbung amunisi musuh. Apinya naik tinggi di atas Greyford."
			}
		}
	},
	{
		"id": "patroli",
		"number": "06",
		"title": "Lampu Terakhir",
		"grid": "E4",
		"place": "Tepi hutan paling timur",
		"target": [
			648,
			296
		],
		"mark": "Regu patroli",
		"radius": 110,
		"friendly": true,
		"nerve": 1,
		"limit": 240000,
		"call": "call6",
		"order": "order6",
		"request": "LENTERA, tepat di atas regu. Waktu empat menit",
		"premise": "Regu patroli tersesat jauh di timur dan sebentar lagi masuk jalur musuh. Kirim Lentera tepat di atas mereka dengan isian penuh sebelum empat menit habis. Ini jarak terjauh turret, dan angin ikut membelokkan peluru.",
		"timeUp": "Empat menit habis. Regu patroli sudah masuk jalur musuh dan tidak terlihat lagi.",
		"accepts": {
			"Lentera": {
				"keys": [
					"patrolLit"
				],
				"done": "Regu patroli menemukan jalan pulang",
				"win": "Lentera di atas tepi hutan timur memandu regu patroli pulang sebelum waktunya habis."
			}
		}
	},
	{
		"id": "jembatan",
		"number": "07",
		"title": "Jembatan dan Penjaganya",
		"grid": "B3–C3",
		"place": "Sungai Kelabu dan sarang senapan di sisi utara",
		"target": [
			330,
			215
		],
		"mark": "Sarang senapan",
		"radius": 100,
		"friendly": false,
		"shells": 8,
		"call": "call7",
		"order": "order7",
		"request": "Dua pekerjaan berurutan: sarang senapan, lalu jembatan",
		"premise": "Regu tandu harus menyeberangi Sungai Kelabu malam ini, tetapi sebuah sarang senapan menjaga ujung jembatan. Bungkam atau butakan sarang itu dahulu, lalu tutup jembatan dengan asap. Delapan peluru untuk dua pekerjaan.",
		"accepts": {},
		"stages": [
			{
				"grid": "C3",
				"place": "Sarang senapan, sisi utara jembatan",
				"target": [
					330,
					215
				],
				"mark": "Sarang senapan",
				"radius": 100,
				"friendly": false,
				"nerve": 1,
				"crew": 3,
				"crewWord": "awak senapan",
				"crewPlace": "sarang senapan",
				"order": "order7",
				"request": "GODAM atau TIRAI pada sarang senapan",
				"accepts": {
					"Godam": {
						"keys": [
							"nestDown"
						],
						"done": "Sarang senapan dibungkam",
						"win": "Sarang senapan dibungkam."
					},
					"Tirai": {
						"keys": [
							"nestBlind"
						],
						"done": "Sarang senapan dibutakan",
						"win": "Sarang senapan dibutakan."
					}
				}
			},
			{
				"grid": "B3",
				"place": "Jembatan Sungai Kelabu",
				"target": [
					278,
					272
				],
				"mark": "Jembatan",
				"radius": 120,
				"friendly": true,
				"nerve": 0,
				"crew": 0,
				"order": "order7b",
				"request": "TIRAI, tepat di jembatan. Jangan Godam",
				"accepts": {
					"Tirai": {
						"keys": [
							"bridgeDone"
						],
						"done": "Regu tandu telah menyeberang",
						"win": "Sarang senapan sudah lumpuh dan asap menutup jembatan. Regu tandu menyeberang dengan selamat."
					}
				}
			}
		]
	},
	{
		"id": "evakuasi",
		"number": "08",
		"title": "Dusun Tua Mengungsi",
		"grid": "A3–B3",
		"place": "Jalan keluar dan titik kumpul Dusun Tua",
		"target": [
			160,
			230
		],
		"mark": "Jalan keluar dusun",
		"radius": 120,
		"friendly": true,
		"limit": 300000,
		"call": "call8",
		"order": "order8",
		"request": "Dua pekerjaan: TIRAI di jalan keluar dusun, lalu LENTERA di titik kumpul. Lima menit",
		"premise": "Warga Dusun Tua harus keluar malam ini lewat jalan utara, yang terlihat dari bukit musuh. Tutup jalannya dengan asap Tirai, lalu tandai titik kumpul mereka dengan Lentera. Lima menit untuk keduanya, dan ada orang di bawah sana: jangan Godam.",
		"timeUp": "Lima menit habis. Fajar mendekat dan sebagian warga masih di dusun. Mereka tidak bisa menunggu lagi.",
		"timeUpKey": "timeUp8",
		"shells": 8,
		"accepts": {},
		"stages": [
			{
				"grid": "A3",
				"place": "Jalan keluar Dusun Tua",
				"target": [
					160,
					230
				],
				"mark": "Jalan keluar dusun",
				"radius": 120,
				"friendly": true,
				"order": "order8",
				"request": "TIRAI, tepat di jalan keluar dusun. Jangan Godam",
				"accepts": {
					"Tirai": {
						"keys": [
							"smokeRoad"
						],
						"done": "Jalan keluar tertutup asap",
						"win": "Jalan keluar tertutup asap."
					}
				}
			},
			{
				"grid": "B3",
				"place": "Titik kumpul di utara dusun",
				"target": [
					250,
					215
				],
				"mark": "Titik kumpul",
				"radius": 120,
				"friendly": true,
				"order": "order8b",
				"request": "LENTERA, tepat di titik kumpul. Jangan Godam",
				"accepts": {
					"Lentera": {
						"keys": [
							"evacDone"
						],
						"done": "Warga tiba di titik kumpul",
						"win": "Asap menutup jalan dan Lentera memandu seluruh warga Dusun Tua ke titik kumpul."
					}
				}
			}
		]
	},
	{
		"id": "kembar",
		"number": "09",
		"title": "Dua Meriam di Lembah",
		"grid": "D2–E1",
		"place": "Punggung bukit tengah dan puncak bukit timur",
		"target": [
			470,
			150
		],
		"mark": "Meriam pertama",
		"radius": 100,
		"friendly": false,
		"shells": 9,
		"call": "call9",
		"order": "order9",
		"request": "Dua meriam berurutan. Godam atau Tirai untuk masing-masing",
		"premise": "Dua meriam musuh menjaga lembah timur, satu di punggung bukit tengah dan satu di puncak bukit timur. Konvoi tidak akan lewat selama keduanya hidup. Habisi atau butakan satu per satu. Meriam kedua sudah tahu kamu di sini, dan laras yang panas menyebarkan tembakan.",
		"accepts": {},
		"stages": [
			{
				"grid": "D2",
				"place": "Punggung bukit tengah",
				"target": [
					470,
					150
				],
				"mark": "Meriam pertama",
				"radius": 100,
				"friendly": false,
				"nerve": 0,
				"crew": 5,
				"crewWord": "awak meriam",
				"crewPlace": "punggung bukit tengah",
				"order": "order9",
				"request": "GODAM atau TIRAI pada meriam pertama",
				"accepts": {
					"Godam": {
						"keys": [
							"gunADown"
						],
						"done": "Meriam pertama hancur",
						"win": "Meriam pertama hancur."
					},
					"Tirai": {
						"keys": [
							"gunABlind"
						],
						"done": "Meriam pertama dibutakan",
						"win": "Meriam pertama dibutakan."
					}
				}
			},
			{
				"grid": "E1",
				"place": "Puncak bukit timur",
				"target": [
					616,
					110
				],
				"mark": "Meriam kedua",
				"radius": 100,
				"friendly": false,
				"nerve": 1,
				"crew": 6,
				"crewWord": "awak meriam",
				"crewPlace": "bukit timur",
				"order": "order9b",
				"request": "GODAM atau TIRAI pada meriam kedua",
				"accepts": {
					"Godam": {
						"keys": [
							"gunBDown"
						],
						"done": "Kedua meriam dibungkam",
						"win": "Kedua meriam hancur. Lembah terbuka untuk konvoi."
					},
					"Tirai": {
						"keys": [
							"gunBBlind"
						],
						"done": "Kedua meriam dibutakan",
						"win": "Asap membutakan kedua meriam. Lembah terbuka untuk konvoi."
					}
				}
			}
		]
	},
	{
		"id": "gemetar",
		"number": "10",
		"title": "Pengamat yang Gemetar",
		"grid": "C2",
		"place": "Pos pengintai di lereng utara",
		"target": [
			300,
			150
		],
		"mark": "Pos pengintai",
		"radius": 100,
		"friendly": false,
		"nerve": 2,
		"crew": 2,
		"crewWord": "pengintai",
		"crewPlace": "pos pengintai",
		"shells": 5,
		"call": "call10",
		"order": "order10",
		"request": "GODAM atau TIRAI pada pos pengintai. Pengamat baru dan panik",
		"premise": "Pengamat malam ini masih baru dan sudah panik: taksirannya bisa meleset jauh, bahkan terbalik arah. Foto regu depan lebih bisa dipercaya daripada suaranya. Hancurkan atau butakan pos pengintai di lereng utara. Lima peluru saja.",
		"accepts": {
			"Godam": {
				"keys": [
					"postDown"
				],
				"done": "Pos pengintai hancur",
				"win": "Pos pengintai di lereng utara hancur."
			},
			"Tirai": {
				"keys": [
					"postBlind"
				],
				"done": "Pos pengintai dibutakan",
				"win": "Asap membutakan pos pengintai di lereng utara."
			}
		}
	}
]

const SHELLS := {
	"Lentera": {
		"kind": "cahaya",
		"lethal": false,
		"effect": "Cahaya yang menggantung di udara sebagai tanda. Tidak mematikan."
	},
	"Tirai": {
		"kind": "asap",
		"lethal": false,
		"effect": "Awan asap tebal yang menutup pandangan. Tidak mematikan."
	},
	"Godam": {
		"kind": "ledak",
		"lethal": true,
		"effect": "Peluru ledak untuk menghancurkan sasaran. Mematikan: setiap korban dicatat di laporan akhir."
	}
}

const SITES := [
	{
		"name": "Dusun Tua",
		"at": [
			150,
			239
		],
		"radius": 250,
		"people": 9,
		"clip": "civDusun"
	},
	{
		"name": "Dusun Ladang",
		"at": [
			365,
			270
		],
		"radius": 200,
		"people": 6,
		"clip": "civLadang"
	},
	{
		"name": "Gudang",
		"at": [
			542,
			346
		],
		"radius": 180,
		"people": 12,
		"clip": "civGudang"
	},
	{
		"name": "Menara air",
		"at": [
			474,
			297
		],
		"radius": 150,
		"people": 3,
		"clip": "civMenara"
	}
]

const LINES := {
	"call": "Turret... turret, ini Greyford. Kalian dengar saya? Kami tertahan di jalan, dan dari sini semua cabang kelihatan sama.",
	"order": "Oke, dengar baik-baik. Petak D empat, percabangan di dekat menara air. Kami butuh isyarat Lentera tepat di atasnya. Kabutnya tebal, jadi sabar ya. Begitu kelihatan, saya kabari.",
	"interim1": "Sebentar... saya belum lihat apa-apa. Tahan dulu.",
	"interim2": "Tunggu, tunggu. Mata saya masih mencari di kabut.",
	"interim3": "Saya dengar luncurannya. Belum kelihatan jatuhnya.",
	"success1": "Nah! Itu dia! Tepat di atas menara air! Truk pertama sudah belok. Ya ampun... terima kasih, operator.",
	"success2": "Ya, ya, itu tempatnya! Sopir-sopir sudah melihatnya, konvoi mulai jalan. Kerja bagus, turret. Sungguh.",
	"near1": "Hampir! Jatuhnya sudah dekat sekali.",
	"near2": "Sedikit lagi, operator. Tinggal digeser.",
	"miss1": "Oke, saya lihat jatuhnya, tapi bukan di situ.",
	"miss2": "Kelihatan. Sayangnya, masih jauh dari sasaran.",
	"far1": "Waduh... itu jauh sekali dari kami.",
	"wrongShell": "Tapi itu bukan peluru yang kami minta. Baca lagi perintahnya, operator.",
	"ceasefire": "Hentikan! Hentikan tembakan! Itu peluru tajam, jatuhnya dekat sekali dengan orang kami! Greyford, putus.",
	"photo": "Kalau ragu dengan taksiran saya, minta foto ke regu depan. Tapi pelat fotonya cuma dua.",
	"call2": "Turret, ini Greyford lagi. Regu tandu kami terjepit di tepi sungai. Jembatannya terbuka lebar, dan dari seberang ada yang mengawasi.",
	"order2": "Dengar. Petak B tiga, jembatan di atas Sungai Kelabu. Kami butuh peluru asap, Tirai, tepat di jembatan itu. Jangan peluru tajam, orang kami ada di sana. Begitu asapnya naik, mereka menyeberang.",
	"smokeBridge": "Asapnya naik, tepat di jembatan! Regu tandu sudah bergerak... mereka menyeberang. Bagus sekali, turret.",
	"call3": "Turret, Greyford. Ada meriam musuh di bukit timur. Tiap kali truk kami bergerak, mereka menembak. Kami tidak bisa lewat.",
	"order3": "Petak E satu, puncak bukit di hutan timur. Kalian punya dua pilihan. Hantam dengan Godam, peluru ledak, dan meriam itu selesai. Atau tutup dengan Tirai, asap, supaya mereka buta dan kami lolos. Terserah kalian, operator. Yang penting tepat.",
	"heHit": "Kena! Tepat di sarang meriamnya! Mereka diam sekarang. Jalan terbuka, konvoi bergerak. Terima kasih, turret.",
	"smokeHill": "Asapnya menutup puncak bukit! Mereka menembak buta. Konvoi lewat sekarang, tanpa satu korban pun. Kerja halus, operator.",
	"call5": "Turret, ini Greyford. Kami menemukan timbunan amunisi musuh, dan letaknya persis di sebelah gudang pengungsi. Dengar baik-baik. Jangan sampai salah tembak.",
	"order5": "Sasarannya sebuah lumbung, petak D empat, di barat laut gudang pengungsi. Hanya Godam yang bisa meledakkannya. Meleset ke arah gudang, dan orang-orang di sana yang menanggungnya. Hitung dengan teliti.",
	"depotHit": "Meledak! Lumbungnya habis, apinya naik tinggi! Itu sasarannya, turret. Selesai.",
	"call6": "Turret, Greyford. Regu patroli kami tersesat jauh di timur, di balik kabut. Sebentar lagi mereka masuk jalur musuh. Waktu kita empat menit.",
	"order6": "Petak E empat, di tepi hutan paling timur. Itu jarak terjauhmu, pakai isian penuh. Tembakkan Lentera tepat di atas mereka supaya mereka tahu jalan pulang. Empat menit, turret. Setelah itu mereka terlambat.",
	"patrolLit": "Lampunya kelihatan! Mereka melihatnya, mereka berbalik ke arah kita! Luar biasa, turret. Itu tembakan terjauh malam ini.",
	"timeUp": "Waktunya habis, turret. Patroli sudah masuk jalur musuh. Tidak ada lagi yang bisa kita lakukan.",
	"call7": "Turret, Greyford. Regu tandu harus menyeberangi Sungai Kelabu malam ini, tapi sebuah sarang senapan menjaga ujung jembatan. Dua pekerjaan, satu demi satu.",
	"order7": "Pertama, sarang senapan di petak C tiga, di sisi utara jembatan. Godam akan membungkamnya, atau Tirai akan membutakannya. Pilihanmu. Setelah itu saya kabari lagi.",
	"nestDown": "Sarang senapannya diam! Kena telak. Satu selesai.",
	"nestBlind": "Asapnya menelan sarang senapan itu! Mereka menembak sembarangan. Satu selesai.",
	"order7b": "Sekarang jembatannya, petak B tiga. Tirai tepat di atas jembatan supaya regu tandu bisa menyeberang. Awas, kawan kita ada di sana. Jangan pakai Godam.",
	"call8": "Turret, Greyford. Warga Dusun Tua harus keluar malam ini, lewat jalan utara, dan dari bukit musuh jalannya kelihatan. Kami butuh dua hal darimu, dan waktu kita tidak banyak.",
	"order8": "Pertama, Tirai di jalan keluar dusun, petak A tiga. Tutup jalannya dari pandangan musuh. Jangan pakai Godam, ada orang di bawah sana. Setelah itu saya kabari lagi.",
	"smokeRoad": "Asapnya menutup jalan! Warga mulai bergerak, anak-anak digendong. Satu selesai.",
	"order8b": "Sekarang titik kumpul mereka, petak B tiga, di utara dusun. Lentera tepat di atasnya supaya mereka tahu ke mana berjalan. Lima menit sejak awal, turret. Jangan terlambat.",
	"evacDone": "Lampunya kelihatan! Mereka berjalan ke arahnya, semuanya. Dusun Tua kosong, tidak ada yang tertinggal. Terima kasih, turret.",
	"timeUp8": "Waktunya habis, turret. Fajar sudah dekat dan sebagian warga masih di dusun. Kita tidak bisa menunggu lagi.",
	"call9": "Turret, Greyford. Dua meriam musuh menjaga lembah timur, satu di depan, satu di belakang. Konvoi tidak akan lewat selama keduanya hidup. Kita habisi satu per satu.",
	"order9": "Meriam pertama, petak D dua, di punggung bukit tengah. Godam untuk menghancurkannya, atau Tirai untuk membutakannya. Pilihanmu.",
	"gunADown": "Kena! Meriam pertama hancur. Satu lagi.",
	"gunABlind": "Asapnya menelan meriam pertama! Mereka buta. Satu lagi.",
	"order9b": "Sekarang meriam kedua, petak E satu, di puncak bukit timur. Pilihannya sama, Godam atau Tirai. Hati-hati, mereka sudah tahu kita di sini.",
	"gunBDown": "Kena! Kedua meriam diam! Lembahnya terbuka, konvoi bisa lewat. Dua-duanya, turret. Luar biasa.",
	"gunBBlind": "Asap menutup meriam kedua! Keduanya buta sekarang. Lembahnya terbuka, konvoi bisa lewat. Kerja halus.",
	"call10": "Turret... ini Greyford. Pengamat kita malam ini masih baru. Tangannya gemetar, suaranya juga. Jangan percaya semua yang dia bilang.",
	"order10": "Ada pos pengintai musuh di petak C dua, di lereng utara. Godam akan menghabiskannya, atau Tirai akan membutakannya. Taksiran pengamat kasar malam ini. Kalau ada foto dari regu depan, percayai foto itu.",
	"postDown": "Kena! Pos itu... hancur. Kena telak, turret. Maaf, tanganku masih gemetar.",
	"postBlind": "Asapnya menutup pos itu! Mereka tidak bisa melihat apa-apa lagi. Maaf, saya hampir tidak percaya.",
	"bridgeDone": "Asapnya naik, regu tandu menyeberang! Semuanya lewat. Dua pekerjaan selesai, turret. Kerja bagus.",
	"again1": "Betulkan, lalu coba lagi. Kami masih di sini.",
	"again2": "Pelan-pelan saja, tapi jangan terlalu lama.",
	"last": "Operator... kami dengar kalian tinggal punya satu peluru. Hitung baik-baik.",
	"out": "Itu peluru terakhir, ya? Baik... kami cari jalan lain. Greyford, selesai.",
	"unsure1": "Kabutnya tebal sekali. Saya tidak yakin angkanya.",
	"unsure2": "Ini taksiran kasar, ya. Saya hampir tidak lihat apa-apa.",
	"panic1": "Saya... saya tidak tahu lagi. Semua kelihatan sama di kabut ini!",
	"panic2": "Tangan saya gemetar, operator. Ini tebakan saja!",
	"photoSent": "Regu depan sudah memotret. Tandanya ada di petamu.",
	"windShift": "Turret, angin berubah.",
	"windN": "Sekarang dari utara.",
	"windS": "Sekarang dari selatan.",
	"windE": "Sekarang dari timur.",
	"windW": "Sekarang dari barat.",
	"windWeak": "Lemah.",
	"windStrong": "Sedang. Hitung ulang bidikanmu.",
	"fogDense": "Kabut makin pekat di sini. Saya hampir buta.",
	"fogClear": "Kabutnya menipis. Sekarang saya bisa lihat lebih jelas.",
	"civDusun": "Turret! Itu jatuh di Dusun Tua! Masih ada warga di sana!",
	"civLadang": "Itu rumah-rumah di ladang! Ada orang di dalamnya, turret!",
	"civGudang": "Itu gudang! Pengungsi berlindung di dalamnya!",
	"civMenara": "Kalian menghantam menara air! Ada orang di sekitarnya!",
	"call4": "Turret, Greyford. Saya ikut konvoi medis sekarang. Empat truk, penuh orang luka. Kalian dengar?",
	"order4": "Dengar baik-baik. Kami jalan ke timur lewat jalan utama, menuju pos medis. Kabutnya pekat, sopir tidak lihat apa-apa. Tembakkan Lentera ke jalan di depan kami, terus, jangan putus. Di dekat gudang, meriam di bukit timur bisa melihat kami. Tutup kami dengan Tirai di sana. Kabut ini tidak lama. Kami berangkat.",
	"cvLit": "Terang! Jalannya kelihatan. Kami tancap gas.",
	"cvDark": "Cahayanya habis. Gelap lagi, kami merayap. Kirim Lentera ke depan.",
	"cvAhead": "Kami lihat cahaya di depan. Menuju ke sana.",
	"cvFar": "Itu jatuh jauh dari jalan kami. Tidak membantu.",
	"cvZone": "Kami masuk daerah terbuka! Meriam di bukit melihat kami. Tirai, sekarang!",
	"cvHit": "Satu truk kena! Tutup kami, cepat!",
	"cvSmoke": "Asap menutup pandangan mereka. Bagus. Kami lewat.",
	"cvGunDown": "Meriam di bukit hancur. Tidak ada tembakan lagi.",
	"cvOwn": "Hentikan! Itu jatuh di tengah konvoi! Kami kehilangan truk!",
	"cvBoom": "Itu peluru ledak. Hati-hati, turret. Kami ada di jalan ini.",
	"cvHalf": "Separuh jalan. Terus terangi.",
	"cvWin": "Kami sampai di pos medis. Semua truk selamat. Terima kasih, turret.",
	"cvWinSome": "Kami sampai di pos medis. Tidak semua ikut sampai. Tapi yang di sini hidup karena kalian.",
	"cvLost": "Truk terakhir terbakar. Konvoi habis. Greyford... selesai.",
	"cvLate": "Kabutnya terangkat. Mereka melihat kami semua. Terlambat, turret.",
	"short50": "Jatuhnya kependekan, kira-kira lima puluh meter.",
	"short100": "Jatuhnya kependekan, kira-kira seratus meter.",
	"short150": "Jatuhnya kependekan, kira-kira seratus lima puluh meter.",
	"short200": "Jatuhnya kependekan, kira-kira dua ratus meter.",
	"short300": "Jatuhnya kependekan, kira-kira tiga ratus meter.",
	"short400": "Jatuhnya kependekan, kira-kira empat ratus meter.",
	"short600": "Jatuhnya kependekan, kira-kira enam ratus meter.",
	"short800": "Jatuhnya kependekan, kira-kira delapan ratus meter.",
	"shortFar": "Jatuhnya kependekan, lebih dari sembilan ratus meter.",
	"long50": "Jatuhnya kejauhan, lewat kira-kira lima puluh meter.",
	"long100": "Jatuhnya kejauhan, lewat kira-kira seratus meter.",
	"long150": "Jatuhnya kejauhan, lewat kira-kira seratus lima puluh meter.",
	"long200": "Jatuhnya kejauhan, lewat kira-kira dua ratus meter.",
	"long300": "Jatuhnya kejauhan, lewat kira-kira tiga ratus meter.",
	"long400": "Jatuhnya kejauhan, lewat kira-kira empat ratus meter.",
	"long600": "Jatuhnya kejauhan, lewat kira-kira enam ratus meter.",
	"long800": "Jatuhnya kejauhan, lewat kira-kira delapan ratus meter.",
	"longFar": "Jatuhnya kejauhan, lewat lebih dari sembilan ratus meter.",
	"left50": "Melenceng ke kiri, kira-kira lima puluh meter.",
	"left100": "Melenceng ke kiri, kira-kira seratus meter.",
	"left150": "Melenceng ke kiri, kira-kira seratus lima puluh meter.",
	"left200": "Melenceng ke kiri, kira-kira dua ratus meter.",
	"left300": "Melenceng ke kiri, kira-kira tiga ratus meter.",
	"left400": "Melenceng ke kiri, kira-kira empat ratus meter.",
	"left600": "Melenceng ke kiri, kira-kira enam ratus meter.",
	"left800": "Melenceng ke kiri, kira-kira delapan ratus meter.",
	"leftFar": "Melenceng ke kiri, lebih dari sembilan ratus meter.",
	"right50": "Melenceng ke kanan, kira-kira lima puluh meter.",
	"right100": "Melenceng ke kanan, kira-kira seratus meter.",
	"right150": "Melenceng ke kanan, kira-kira seratus lima puluh meter.",
	"right200": "Melenceng ke kanan, kira-kira dua ratus meter.",
	"right300": "Melenceng ke kanan, kira-kira tiga ratus meter.",
	"right400": "Melenceng ke kanan, kira-kira empat ratus meter.",
	"right600": "Melenceng ke kanan, kira-kira enam ratus meter.",
	"right800": "Melenceng ke kanan, kira-kira delapan ratus meter.",
	"rightFar": "Melenceng ke kanan, lebih dari sembilan ratus meter."
}
