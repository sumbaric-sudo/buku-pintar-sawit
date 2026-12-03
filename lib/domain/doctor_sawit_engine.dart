class SymptomCase {
  const SymptomCase({
    required this.id,
    required this.title,
    required this.suspectedCause,
    required this.categoryLabel,
    required this.baseScore,
    required this.evidenceChecks,
    required this.openProtocol,
    required this.lockedRemediation,
    required this.recheckDays,
  });

  final String id;
  final String title;
  final String suspectedCause;
  final String categoryLabel;
  final int baseScore;
  final List<({String label, int points})> evidenceChecks;
  final List<String> openProtocol;
  final List<String> lockedRemediation;
  final int recheckDays;
}

class DoctorSawitCatalog {
  const DoctorSawitCatalog._();

  static const List<SymptomCase> cases = [
    SymptomCase(
      id: 'k_deficiency',
      title: 'Bercak Jingga Tembus Cahaya pada Daun Tua',
      suspectedCause: 'Defisiensi Kalium (K) / Confluent Orange Spotting',
      categoryLabel: 'Kahat Hara Kalium',
      baseScore: 35,
      evidenceChecks: [
        (label: 'Bercak jingga tembus cahaya saat diterawang ke langit', points: 25),
        (label: 'Gejala dimulai dari pelepah bawah/tua lalu naik ke atas', points: 20),
        (label: 'Pemupukan MOP/KCl terlambat lebih dari 6 bulan', points: 20),
      ],
      openProtocol: [
        'Terawang anak daun ke arah cahaya matahari untuk membedakan bercak transparan jingga vs jamur daun.',
        'Periksa catatan riwayat pemupukan MOP/NPK dalam 12 bulan terakhir.',
      ],
      lockedRemediation: [
        'Tambahkan pupuk ekstra MOP (KCl) 1.0–1.5 kg/pokok di piringan bersih saat tanah lembap.',
        'Jaga kelembapan piringan dengan susunan pelepah di gawangan mati.',
      ],
      recheckDays: 60,
    ),
    SymptomCase(
      id: 'mg_deficiency',
      title: 'Daun Tua Menguning Cerah di Sisi Terkena Matahari',
      suspectedCause: 'Defisiensi Magnesium (Mg)',
      categoryLabel: 'Kahat Hara Magnesium',
      baseScore: 35,
      evidenceChecks: [
        (label: 'Warna kuning jingga cerah hanya pada bagian daun yang terkena sinar matahari langsung', points: 25),
        (label: 'Bagian daun yang ternaungi pelepah lain tetap berwarna hijau segar', points: 25),
        (label: 'Tanah berpasir atau PMK masam tanpa aplikasi Dolomit > 1 tahun', points: 15),
      ],
      openProtocol: [
        'Bandingkan warna anak daun yang ternaungi vs yang terkena sinar matahari penuh.',
        'Cek apakah pelepah bawah mengering lebih cepat dari ujung daun.',
      ],
      lockedRemediation: [
        'Aplikasikan Dolomit 1.5–2.0 kg/pokok (atau Kieserite 1.0 kg/pokok) merata di piringan.',
        'Pastikan jeda minimal 14 hari dari penaburan Urea atau RP.',
      ],
      recheckDays: 45,
    ),
    SymptomCase(
      id: 'boron_deficiency',
      title: 'Ujung Daun Muda Berkerut / Membentuk Kait (Hook Leaf)',
      suspectedCause: 'Defisiensi Boron (B)',
      categoryLabel: 'Kahat Hara Mikro Boron',
      baseScore: 40,
      evidenceChecks: [
        (label: 'Ujung anak daun muda melipat tajam seperti mata pancing (hook leaf)', points: 25),
        (label: 'Helai daun muda mengerut/kaku atau muncul daun sirip ikan (little leaf)', points: 20),
        (label: 'Belum pernah diberi pupuk Borate dalam 12 bulan terakhir', points: 15),
      ],
      openProtocol: [
        'Amati 3 pelepah termuda di bagian tajuk atas untuk mencari ujung anak daun berkait.',
        'Pastikan tidak ada bekas gigitan kumbang tanduk pada pangkal pelepah.',
      ],
      lockedRemediation: [
        'Taburkan Borate (HGFB 46%) dosis TEPAT 100 gram (1 ons) per pokok di ketiak pelepah atau piringan dalam.',
        'JANGAN melebihi 150 gram/pokok karena Boron beracun jika overdosis.',
      ],
      recheckDays: 60,
    ),
    SymptomCase(
      id: 'ganoderma_bsr',
      title: 'Pelepah Bawah Sengkleh Menggantung Seperti Rok & Muncul Jamur Pangkal',
      suspectedCause: 'Busuk Pangkal Batang (Ganoderma boninense)',
      categoryLabel: 'Penyakit Jamur Tular Tanah',
      baseScore: 30,
      evidenceChecks: [
        (label: 'Lebih dari 3 pelepah tombak (janur) belum membuka di pucuk', points: 20),
        (label: 'Ditemukan badan buah jamur (conk) coklat mengilap bertepi putih di pangkal batang', points: 35),
        (label: 'Pangkal batang berlubang atau jaringan dalam membusuk coklat kering', points: 15),
      ],
      openProtocol: [
        'Bersihkan gulma di pangkal batang lalu periksa keliling batang hingga 50 cm dari tanah.',
        'Amati jumlah daun tombak yang menumpuk tidak membuka di mahkota tajuk.',
      ],
      lockedRemediation: [
        'Gali parit isolasi kedalaman 60 cm mengelilingi pokok sakit agar akar tidak menulari pokok sehat.',
        'Lakukan pembumbunan tanah (mounding) setinggi 75 cm di pangkal batang + aplikasi Trichoderma.',
        'Jika >50% lingkar batang busuk, tebang dan cacah bonggol untuk mencegah penyebaran spora.',
      ],
      recheckDays: 30,
    ),
    SymptomCase(
      id: 'oryctes_beetle',
      title: 'Potongan Daun Simetris Bentuk Huruf V di Pucuk Muda',
      suspectedCause: 'Serangan Kumbang Tanduk (Oryctes rhinoceros)',
      categoryLabel: 'Hama Kumbang Tanduk',
      baseScore: 40,
      evidenceChecks: [
        (label: 'Pelepah muda terpotong simetris berbentuk huruf V atau kipas', points: 25),
        (label: 'Terdapat lubang gerekan beserta serbuk serat kayu pada pangkal pelepah muda', points: 25),
        (label: 'Ada tumpukan tandan kosong atau batang lapuk di sekitar blok', points: 10),
      ],
      openProtocol: [
        'Periksa pangkal pelepah muda untuk memastikan lubang gerekan masih baru (serat masih segar).',
        'Cek tumpukan janjang kosong atau tunggul lapuk sebagai sarang larva.',
      ],
      lockedRemediation: [
        'Pasang perangkap feromon (Ferotrap) 1 unit per 2 hektare di pinggir blok.',
        'Taburkan insektisida butiran (karbosulfan/fipronil) pada ketiak 3 pelepah termuda sesuai label.',
        'Musnahkan/sebarkan tumpukan bahan organik lapuk tempat berkembang biak larva.',
      ],
      recheckDays: 21,
    ),
  ];
}
