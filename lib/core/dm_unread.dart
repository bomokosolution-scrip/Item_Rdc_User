import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:item_rdc/core/chat_service.dart';

/// Nombre total de messages privés non lus (pastille rouge de l'application).
/// Écoute seulement MES conversations : très peu de lectures.
class DmUnread extends ChangeNotifier {
  DmUnread._();
  static final DmUnread instance = DmUnread._();

  int count = 0;
  String? _uid;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _sub;

  /// Messages non lus d'une conversation pour [uid].
  static int unreadOf(Map<String, dynamic> dm, String uid) {
    final u = dm['unread'];
    if (u is Map) {
      final v = u[uid];
      return v is num ? v.toInt() : 0;
    }
    // Anciennes conversations (sans compteur) : 1 si le dernier message n'est pas lu.
    final last = dm['lastAt'];
    final read = (dm['reads'] as Map?)?[uid];
    if (dm['lastSender'] != null && dm['lastSender'] != uid && last is Timestamp) {
      if (read is! Timestamp || read.compareTo(last) < 0) return 1;
    }
    return 0;
  }

  void start(String uid) {
    if (_uid == uid) return;
    stop();
    _uid = uid;
    _sub = ChatService.myDms(uid).listen((snap) {
      var n = 0;
      for (final d in snap.docs) {
        n += unreadOf(d.data(), uid);
      }
      if (n != count) {
        count = n;
        notifyListeners();
      }
    }, onError: (_) {});
  }

  void stop() {
    _sub?.cancel();
    _sub = null;
    _uid = null;
    if (count != 0) {
      count = 0;
      notifyListeners();
    }
  }
}

/// Demande d'ouverture d'un volet de la Discussion (0 groupe, 1 entraide, 2 privé).
class ChatNav {
  ChatNav._();
  static final ValueNotifier<int?> request = ValueNotifier<int?>(null);
}
