import 'package:ambang_core/ambang_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/gen/app_localizations.dart';
import '../../core/providers.dart';

const _levelSoal = ['mudah', 'sedang', 'sulit'];
const _statusSoal = ['draft', 'review', 'published', 'retired'];
const _hurufOpsi = ['A', 'B', 'C', 'D', 'E'];

/// Editor satu soal (T-202). [idSoal] null = soal baru.
class EditorSoalPage extends ConsumerStatefulWidget {
  const EditorSoalPage({super.key, this.idSoal});

  final String? idSoal;

  @override
  ConsumerState<EditorSoalPage> createState() => _EditorSoalPageState();
}

class _EditorSoalPageState extends ConsumerState<EditorSoalPage> {
  final _stem = TextEditingController();
  final _penjelasan = TextEditingController();
  final _teksOpsi = [for (final _ in _hurufOpsi) TextEditingController()];

  String _id = '';
  Subtes _subtes = Subtes.twk;
  String? _topik;
  String _level = 'sedang';
  String _status = 'draft';
  String? _stemMedia;
  String _sumber = 'original';

  /// TWK/TIU: huruf kunci. TKP: bobot per opsi.
  String _kunci = 'A';
  final List<int> _bobotTkp = [1, 2, 3, 4, 5];

  bool _siap = false;
  bool _simpan = false;
  List<String> _kesalahan = const [];

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    final repo = ref.read(bankSoalRepositoryProvider);
    final id = widget.idSoal;
    if (id == null) {
      _id = await repo.idBerikutnya(_subtes);
    } else {
      final d = await repo.ambilSoal(id);
      if (d != null) {
        _id = d.soal.id;
        _subtes = Subtes.dariKode(d.soal.subtes);
        _topik = d.soal.topik;
        _level = d.soal.level;
        _status = d.soal.status;
        _stemMedia = d.soal.stemMedia;
        _sumber = d.soal.sumber;
        _stem.text = d.soal.stem;
        _penjelasan.text = d.soal.penjelasan;
        for (final o in d.opsi) {
          final i = _hurufOpsi.indexOf(o.label);
          if (i < 0) continue;
          _teksOpsi[i].text = o.teks;
          _bobotTkp[i] = o.bobot;
          if (o.bobot == 5) _kunci = o.label;
        }
      }
    }
    if (mounted) setState(() => _siap = true);
  }

  @override
  void dispose() {
    _stem.dispose();
    _penjelasan.dispose();
    for (final c in _teksOpsi) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _ganti(Subtes s) async {
    final repo = ref.read(bankSoalRepositoryProvider);
    final baru = widget.idSoal == null ? await repo.idBerikutnya(s) : _id;
    setState(() {
      _subtes = s;
      _topik = null;
      _id = baru;
    });
  }

  Future<void> _simpanSoal() async {
    final topik = _topik;
    final soal = <String, dynamic>{
      'id': _id,
      'subtes': _subtes.kode,
      'topik': topik ?? '',
      'level': _level,
      'stem': _stem.text.trim(),
      'penjelasan': _penjelasan.text.trim(),
      'sumber': _sumber,
      'status': _status,
      if (_stemMedia != null) 'stem_media': _stemMedia,
      'options': [
        for (var i = 0; i < 5; i++)
          {
            'label': _hurufOpsi[i],
            'teks': _teksOpsi[i].text.trim(),
            'bobot': _subtes == Subtes.tkp ? _bobotTkp[i] : (_hurufOpsi[i] == _kunci ? 5 : 0),
          },
      ],
    };
    setState(() => _simpan = true);
    final err = await ref.read(bankSoalRepositoryProvider).simpanSoal(soal);
    if (!mounted) return;
    setState(() {
      _simpan = false;
      _kesalahan = err;
    });
    if (err.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).editorTersimpan)),
      );
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tema = Theme.of(context).textTheme;
    final p = context.palet;
    final topikSubtes = [
      for (final e in kDaftarTopik.entries)
        if (e.value == _subtes.kode) e.key,
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.idSoal == null ? l10n.editorBaru : l10n.editorUbah),
      ),
      body: SafeArea(
        child: !_siap
            ? const Center(child: CircularProgressIndicator())
            : Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: ListView(
                    padding: const EdgeInsets.all(AmbangJarak.s4),
                    children: [
                      Text(_id, style: context.teksAmbang.angka),
                      const SizedBox(height: AmbangJarak.s3),
                      Wrap(
                        spacing: AmbangJarak.s2,
                        children: [
                          for (final s in Subtes.values)
                            ChoiceChip(
                              label: Text(s.kode),
                              selected: _subtes == s,
                              // Subtes soal yang sudah ada tidak diubah: id memuat subtes.
                              onSelected: widget.idSoal == null ? (_) => _ganti(s) : null,
                            ),
                        ],
                      ),
                      const SizedBox(height: AmbangJarak.s3),
                      DropdownButtonFormField<String>(
                        key: ValueKey('topik-${_subtes.kode}'),
                        initialValue: topikSubtes.contains(_topik) ? _topik : null,
                        isExpanded: true,
                        decoration: InputDecoration(labelText: l10n.editorTopik),
                        items: [
                          for (final t in topikSubtes)
                            DropdownMenuItem(value: t, child: Text(namaTopik(t))),
                        ],
                        onChanged: (v) => setState(() => _topik = v),
                      ),
                      const SizedBox(height: AmbangJarak.s3),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: _level,
                              decoration: InputDecoration(labelText: l10n.editorLevel),
                              items: [
                                for (final x in _levelSoal) DropdownMenuItem(value: x, child: Text(x)),
                              ],
                              onChanged: (v) => setState(() => _level = v ?? _level),
                            ),
                          ),
                          const SizedBox(width: AmbangJarak.s3),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: _status,
                              decoration: InputDecoration(labelText: l10n.editorStatus),
                              items: [
                                for (final x in _statusSoal) DropdownMenuItem(value: x, child: Text(x)),
                              ],
                              onChanged: (v) => setState(() => _status = v ?? _status),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AmbangJarak.s4),
                      TextField(
                        controller: _stem,
                        minLines: 3,
                        maxLines: 8,
                        decoration: InputDecoration(
                          labelText: l10n.editorStem,
                          alignLabelWithHint: true,
                        ),
                      ),
                      const SizedBox(height: AmbangJarak.s4),
                      Text(
                        _subtes == Subtes.tkp ? l10n.editorOpsiTkp : l10n.editorOpsiKunci,
                        style: tema.titleSmall,
                      ),
                      const SizedBox(height: AmbangJarak.s2),
                      RadioGroup<String>(
                        groupValue: _kunci,
                        onChanged: (v) => setState(() => _kunci = v ?? _kunci),
                        child: Column(
                          children: [
                            for (var i = 0; i < 5; i++)
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (_subtes == Subtes.tkp)
                                    SizedBox(
                                      width: 72,
                                      child: DropdownButtonFormField<int>(
                                        initialValue: _bobotTkp[i],
                                        decoration: InputDecoration(labelText: _hurufOpsi[i]),
                                        items: [
                                          for (var b = 1; b <= 5; b++)
                                            DropdownMenuItem(value: b, child: Text('$b')),
                                        ],
                                        onChanged: (v) => setState(() => _bobotTkp[i] = v ?? _bobotTkp[i]),
                                      ),
                                    )
                                  else
                                    Radio<String>(value: _hurufOpsi[i]),
                                  const SizedBox(width: AmbangJarak.s2),
                                  Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.only(bottom: AmbangJarak.s2),
                                      child: TextField(
                                        controller: _teksOpsi[i],
                                        minLines: 1,
                                        maxLines: 4,
                                        decoration: InputDecoration(
                                          labelText: _subtes == Subtes.tkp
                                              ? l10n.editorTeksOpsi(_hurufOpsi[i])
                                              : '${_hurufOpsi[i]}${_hurufOpsi[i] == _kunci ? " (${l10n.editorKunci})" : ""}',
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AmbangJarak.s2),
                      TextField(
                        controller: _penjelasan,
                        minLines: 3,
                        maxLines: 8,
                        decoration: InputDecoration(
                          labelText: l10n.editorPenjelasan,
                          alignLabelWithHint: true,
                        ),
                      ),
                      if (_kesalahan.isNotEmpty) ...[
                        const SizedBox(height: AmbangJarak.s4),
                        Row(
                          children: [
                            Icon(Icons.error_outline, color: p.gugur),
                            const SizedBox(width: AmbangJarak.s2),
                            Text(l10n.editorGagal, style: tema.titleMedium),
                          ],
                        ),
                        for (final k in _kesalahan)
                          Padding(
                            padding: const EdgeInsets.only(top: AmbangJarak.s1),
                            child: Text('• $k', style: tema.bodySmall),
                          ),
                      ],
                      const SizedBox(height: AmbangJarak.s5),
                      FilledButton(
                        onPressed: _simpan ? null : _simpanSoal,
                        child: Text(l10n.editorSimpan),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}
