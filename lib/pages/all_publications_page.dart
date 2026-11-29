import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:item_rdc/core/sorting.dart';
import 'package:item_rdc/pages/dm_pages.dart';
import 'package:item_rdc/pages/document_viewer_page.dart';
import 'package:item_rdc/widgets/media_tile.dart';
import 'package:item_rdc/widgets/ui.dart';

/// Publications validées de TOUS les utilisateurs (ouvrages et documents).
class AllPublicationsPage extends StatefulWidget {
  const AllPublicationsPage({super.key});

  @override
  State<AllPublicationsPage> createState() => _AllPublicationsPageState();
}

class _AllPublicationsPageState extends State<AllPublicationsPage> {
  // Pas de orderBy : évite un index composite ; le tri se fait sur l'appareil.
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _stream = FirebaseFirestore.instance
      .collection('publications')
      .where('status', isEqualTo: 'approved')
      .limit(200)
      .snapshots();

  final _search = TextEditingController();
  String _query = '';
  String _kind = 'all'; // all | work | document
  SortMode _sort = SortMode.newest;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  String _where(Map<String, dynamic> d) {
    if ('${d['kind'] ?? 'work'}' == 'document') {
      final sub = '${d['subFolderTitle'] ?? ''}'.trim();
      return 'Document · ${d['folderTitle'] ?? ''}${sub.isEmpty ? '' : ' › $sub'}';
    }
    return '${d['type'] ?? ''} · ${d['universityName'] ?? ''}';
  }

  @override
  Widget build(BuildContext context) {
    final me = FirebaseAuth.instance.currentUser?.uid;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text("Publications")),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _stream,
        builder: (context, snap) {
          if (snap.hasError) {
            return const EmptyState(
              icon: Icons.error_outline_rounded,
              title: "Chargement impossible",
              message: "Vérifiez votre connexion et réessayez.",
            );
          }
          if (!snap.hasData) return const SkeletonList();

          final q = _query.toLowerCase();
          final filtered = snap.data!.docs.where((doc) {
            final d = doc.data();
            final kind = '${d['kind'] ?? 'work'}';
            if (_kind != 'all' && kind != _kind) return false;
            if (q.isEmpty) return true;
            return '${d['title'] ?? ''}'.toLowerCase().contains(q) ||
                '${d['ownerName'] ?? ''}'.toLowerCase().contains(q) ||
                '${d['universityName'] ?? ''}'.toLowerCase().contains(q) ||
                '${d['academicYear'] ?? ''}'.contains(q);
          });

          final docs = Sorting.apply<QueryDocumentSnapshot<Map<String, dynamic>>>(
            filtered,
            _sort,
            title: (d) => '${d.data()['title'] ?? ''}',
            date: (d) => Sorting.dateOf(d.data()['reviewedAt'] ?? d.data()['createdAt']),
          );

          return ListView(
            padding: const EdgeInsets.only(bottom: 40),
            children: [
              SearchPill(
                controller: _search,
                hint: "Rechercher un titre, un auteur, une université…",
                onChanged: (v) => setState(() => _query = v),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                child: Wrap(
                  spacing: 8,
                  children: [
                    for (final f in const [
                      ['all', 'Tout'],
                      ['work', 'Ouvrages'],
                      ['document', 'Documents'],
                    ])
                      ChoiceChip(
                        label: Text(f[1]),
                        selected: _kind == f[0],
                        showCheckmark: false,
                        onSelected: (_) => setState(() => _kind = f[0]),
                      ),
                  ],
                ),
              ),
              SortBar(
                showViewMode: true,
                value: _sort,
                allowCount: false,
                onChanged: (m) => setState(() => _sort = m),
                trailing: "${docs.length} publication(s)",
              ),
              if (docs.isEmpty)
                EmptyState(
                  icon: Icons.menu_book_rounded,
                  title: snap.data!.docs.isEmpty ? "Aucune publication" : "Aucun résultat",
                  message: "Les ouvrages et documents validés apparaîtront ici.",
                ),
              for (final p in docs)
                Builder(builder: (context) {
                  final d = p.data();
                  final authorUid = '${d['uid'] ?? ''}';
                  final owner = '${d['ownerName'] ?? ''}';
                  final url = '${d['fileUrl'] ?? ''}';
                  final title = '${d['title'] ?? ''}';
                  return MediaTile(
                    title: title,
                    url: url,
                    cover: '${d['coverUrl'] ?? ''}',
                    owner: owner,
                    details: '${d['details'] ?? ''}',
                    meta: _where(d),
                    year: '${d['academicYear'] ?? ''}',
                    date: Sorting.dateOf(d['reviewedAt'] ?? d['createdAt']),
                    icon: fileIconFor(url),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => DocumentViewerPage(url: url, title: title),
                      ),
                    ),
                    onContact: authorUid.isEmpty || authorUid == me
                        ? null
                        : () => openDmWith(
                              context,
                              otherUid: authorUid,
                              otherLabel: owner.isEmpty ? 'Auteur' : owner,
                              aboutTitle: title,
                            ),
                  );
                }),
              if (docs.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
                  child: Text(
                    "Astuce : en affichage « Détails » ou « Grand », touchez « Contacter l'auteur » pour lui écrire.",
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: theme.textTheme.bodyMedium?.color),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
