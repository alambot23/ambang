// Daftar topik resmi aplikasi (satu-satunya sumber; tidak ada tabel topik di database).
//
// Kelompok (segmen pertama id) dipakai blueprint PRD 12.3.

const Map<String, String> kDaftarTopik = {
  // TWK
  'pilar_negara.pancasila': 'TWK',
  'pilar_negara.uud1945': 'TWK',
  'pilar_negara.bhinneka_tunggal_ika': 'TWK',
  'pilar_negara.nkri': 'TWK',
  'pilar_negara.lembaga_negara': 'TWK',
  'pilar_negara.umum': 'TWK',
  'nasionalisme.sejarah_kemerdekaan': 'TWK',
  'nasionalisme.wawasan_kebangsaan': 'TWK',
  'nasionalisme.tokoh': 'TWK',
  'nasionalisme.hari_nasional': 'TWK',
  'integritas.gratifikasi': 'TWK',
  'integritas.antikorupsi': 'TWK',
  'integritas.nilai_antikorupsi': 'TWK',
  'bela_negara.dasar_hukum': 'TWK',
  'bela_negara.nilai_dasar': 'TWK',
  'bahasa_indonesia.kata_baku': 'TWK',
  'bahasa_indonesia.ejaan': 'TWK',
  // TIU
  'verbal.antonim': 'TIU',
  'verbal.sinonim': 'TIU',
  'verbal.analogi': 'TIU',
  'numerik.deret': 'TIU',
  'numerik.aritmetika': 'TIU',
  'numerik.soal_cerita': 'TIU',
  'numerik.pekerjaan': 'TIU',
  'numerik.rata_rata': 'TIU',
  'logika.silogisme': 'TIU',
  'logika.penalaran_urutan': 'TIU',
  'logika.pola_huruf': 'TIU',
  'logika.analitis': 'TIU',
  'figural.analogi': 'TIU',
  'figural.serial': 'TIU',
  'figural.ketidaksamaan': 'TIU',
  // TKP
  'pelayanan_publik': 'TKP',
  'jejaring_kerja': 'TKP',
  'sosial_budaya': 'TKP',
  'tik': 'TKP',
  'profesionalisme': 'TKP',
  'profesionalisme.integritas': 'TKP',
  'anti_radikalisme': 'TKP',
};

/// Segmen pertama id topik, misalnya 'pilar_negara.pancasila' -> 'pilar_negara'.
String kelompokTopik(String topik) => topik.split('.').first;
