# Dibuat oleh tools/export-web-assets.cjs. Jangan diubah dengan tangan.
class_name Content
extends RefCounted

const MISSION := {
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
}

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
	"again1": "Betulkan, lalu coba lagi. Kami masih di sini.",
	"again2": "Pelan-pelan saja, tapi jangan terlalu lama.",
	"last": "Operator... kami dengar kalian tinggal punya satu peluru. Hitung baik-baik.",
	"out": "Itu peluru terakhir, ya? Baik... kami cari jalan lain. Greyford, selesai.",
	"unsure1": "Kabutnya tebal sekali. Saya tidak yakin angkanya.",
	"unsure2": "Ini taksiran kasar, ya. Saya hampir tidak lihat apa-apa.",
	"panic1": "Saya... saya tidak tahu lagi. Semua kelihatan sama di kabut ini!",
	"panic2": "Tangan saya gemetar, operator. Ini tebakan saja!",
	"civDusun": "Turret! Itu jatuh di Dusun Tua! Masih ada warga di sana!",
	"civLadang": "Itu rumah-rumah di ladang! Ada orang di dalamnya, turret!",
	"civGudang": "Itu gudang! Pengungsi berlindung di dalamnya!",
	"civMenara": "Kalian menghantam menara air! Ada orang di sekitarnya!",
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
