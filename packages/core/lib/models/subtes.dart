enum Subtes {
  twk('TWK'),
  tiu('TIU'),
  tkp('TKP');

  const Subtes(this.kode);

  /// Kode seperti tersimpan di database: 'TWK', 'TIU', 'TKP'.
  final String kode;

  static Subtes dariKode(String kode) => Subtes.values.firstWhere(
        (s) => s.kode == kode,
        orElse: () => throw ArgumentError.value(kode, 'kode', 'Subtes tidak dikenal'),
      );
}
