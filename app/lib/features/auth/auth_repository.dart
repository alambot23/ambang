import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// Identitas pengguna. [uid] menjadi pemilik data lokal (attempts.user_id).
class AkunPengguna {
  const AkunPengguna({required this.uid, this.nama, this.email, this.foto});

  final String uid;
  final String? nama;
  final String? email;
  final String? foto;

  /// Akun tamu: datanya hanya di perangkat ini dan tidak terikat Google.
  bool get tamu => uid == AkunPengguna.uidTamu;

  static const uidTamu = 'tamu';
}

class MasukDibatalkan implements Exception {
  const MasukDibatalkan();
}

abstract class AuthRepository {
  AkunPengguna? get saatIni;
  Stream<AkunPengguna?> get perubahan;
  Future<void> masukDenganGoogle();
  Future<void> masukSebagaiTamu();
  Future<void> keluar();
}

/// Login Google lewat Firebase Auth (google_sign_in 6.x), ditambah akun tamu
/// lokal. Tamu tidak memakai jaringan; datanya tetap di perangkat ini.
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({FirebaseAuth? auth, GoogleSignIn? google})
      : _auth = auth ?? FirebaseAuth.instance,
        _google = google ?? GoogleSignIn();

  final FirebaseAuth _auth;
  final GoogleSignIn _google;
  final _tamuKontrol = StreamController<AkunPengguna?>.broadcast();
  AkunPengguna? _tamu;

  AkunPengguna? _dari(User? u) => u == null
      ? null
      : AkunPengguna(uid: u.uid, nama: u.displayName, email: u.email, foto: u.photoURL);

  @override
  AkunPengguna? get saatIni => _dari(_auth.currentUser) ?? _tamu;

  @override
  Stream<AkunPengguna?> get perubahan async* {
    final gabung = StreamController<AkunPengguna?>();
    final a = _auth.authStateChanges().listen((u) => gabung.add(_dari(u) ?? _tamu));
    final b = _tamuKontrol.stream.listen((t) => gabung.add(_dari(_auth.currentUser) ?? t));
    try {
      yield* gabung.stream;
    } finally {
      await a.cancel();
      await b.cancel();
      await gabung.close();
    }
  }

  @override
  Future<void> masukDenganGoogle() async {
    final akun = await _google.signIn();
    if (akun == null) throw const MasukDibatalkan();
    final auth = await akun.authentication;
    final kredensial = GoogleAuthProvider.credential(
      accessToken: auth.accessToken,
      idToken: auth.idToken,
    );
    _tamu = null;
    await _auth.signInWithCredential(kredensial);
  }

  @override
  Future<void> masukSebagaiTamu() async {
    _tamu = const AkunPengguna(uid: AkunPengguna.uidTamu, nama: 'Tamu');
    _tamuKontrol.add(_tamu);
  }

  @override
  Future<void> keluar() async {
    _tamu = null;
    try {
      await _google.signOut();
      await _auth.signOut();
    } finally {
      _tamuKontrol.add(null);
    }
  }
}

/// Dipakai bila Firebase belum dikonfigurasi (`flutterfire configure` belum
/// dijalankan). Hanya untuk pengembangan.
class TamuAuthRepository implements AuthRepository {
  final _pengendali = StreamController<AkunPengguna?>.broadcast();
  AkunPengguna? _saatIni;

  @override
  AkunPengguna? get saatIni => _saatIni;

  @override
  Stream<AkunPengguna?> get perubahan => _pengendali.stream;

  @override
  Future<void> masukDenganGoogle() =>
      throw UnsupportedError('Firebase belum dikonfigurasi.');

  @override
  Future<void> masukSebagaiTamu() async {
    _saatIni = const AkunPengguna(uid: AkunPengguna.uidTamu, nama: 'Tamu');
    _pengendali.add(_saatIni);
  }

  @override
  Future<void> keluar() async {
    _saatIni = null;
    _pengendali.add(null);
  }
}
