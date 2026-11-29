import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

/// État « en ligne » des autres utilisateurs (pastille verte).
///
/// Lecture économe : on ne lit que les comptes affichés à l'écran, et au plus
/// toutes les 75 s par compte (voir [ensure]).
class PresenceService extends ChangeNotifier {
  PresenceService._();
  static final PresenceService instance = PresenceService._();

  static const Duration _window = Duration(minutes: 3);
  static const Duration _ttl = Duration(seconds: 75);

  final Map<String, DateTime> _lastSeen = {};
  final Map<String, bool> _flag = {};
  final Map<String, DateTime> _fetchedAt = {};

  bool isOnline(String uid) {
    final seen = _lastSeen[uid];
    if (seen == null || _flag[uid] != true) return false;
    return DateTime.now().difference(seen) < _window;
  }

  /// Charge (si nécessaire) la présence de ces comptes.
  Future<void> ensure(Iterable<String> uids) async {
    final now = DateTime.now();
    final need = uids
        .where((u) => u.isNotEmpty)
        .toSet()
        .where((u) {
          final t = _fetchedAt[u];
          return t == null || now.difference(t) > _ttl;
        })
        .toList();
    if (need.isEmpty) return;

    var changed = false;
    for (var i = 0; i < need.length; i += 10) {
      final chunk = need.sublist(i, i + 10 > need.length ? need.length : i + 10);
      try {
        final snap = await FirebaseFirestore.instance
            .collection('presence')
            .where(FieldPath.documentId, whereIn: chunk)
            .get();
        for (final u in chunk) {
          _fetchedAt[u] = now;
        }
        for (final d in snap.docs) {
          final data = d.data();
          final seen = data['lastSeen'];
          _flag[d.id] = data['online'] == true;
          if (seen is Timestamp) _lastSeen[d.id] = seen.toDate();
          changed = true;
        }
      } catch (_) {
        // Hors ligne / règle absente : on réessaiera plus tard.
      }
    }
    if (changed) notifyListeners();
  }
}

/// Petite pastille verte si l'utilisateur est en ligne.
class OnlineDot extends StatelessWidget {
  final String uid;
  final double size;
  const OnlineDot({super.key, required this.uid, this.size = 9});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: PresenceService.instance,
      builder: (context, _) {
        if (!PresenceService.instance.isOnline(uid)) return const SizedBox.shrink();
        return Container(
          width: size,
          height: size,
          margin: const EdgeInsets.only(right: 5),
          decoration: BoxDecoration(
            color: const Color(0xFF2ECC71),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 1.2),
          ),
        );
      },
    );
  }
}
