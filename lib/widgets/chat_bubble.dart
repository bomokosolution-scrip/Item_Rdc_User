import 'package:flutter/material.dart';
import 'package:item_rdc/core/app_theme.dart';
import 'package:item_rdc/pages/document_viewer_page.dart';
import 'package:item_rdc/widgets/media_tile.dart';
import 'package:url_launcher/url_launcher.dart';

/// Télécharge / ouvre le fichier dans le navigateur (téléchargement du téléphone).
Future<void> downloadUrl(String url) async {
  try {
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  } catch (_) {}
}

/// Bloc de citation : « Réponse à … ».
class ReplyQuote extends StatelessWidget {
  final String pseudo;
  final String text;
  final bool onAccent;
  const ReplyQuote({super.key, required this.pseudo, required this.text, this.onAccent = false});

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.accent(context);
    final base = onAccent ? Colors.white : accent;
    return Container(
      margin: const EdgeInsets.only(bottom: 5),
      padding: const EdgeInsets.fromLTRB(8, 5, 8, 5),
      decoration: BoxDecoration(
        color: base.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(8),
        border: Border(left: BorderSide(color: base, width: 3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            pseudo,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: base),
          ),
          Text(
            text,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12.5,
              color: onAccent ? Colors.white70 : Theme.of(context).textTheme.bodyMedium?.color,
            ),
          ),
        ],
      ),
    );
  }
}

/// Affiche une image en plein écran (zoom possible).
void openImageViewer(BuildContext context, String url) {
  showDialog<void>(
    context: context,
    builder: (ctx) => Dialog.fullscreen(
      backgroundColor: Colors.black,
      child: Stack(
        children: [
          Positioned.fill(
            child: InteractiveViewer(
              minScale: 0.8,
              maxScale: 5,
              child: Center(
                child: Image.network(
                  url,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const Icon(
                    Icons.broken_image_rounded,
                    color: Colors.white54,
                    size: 56,
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Align(
              alignment: Alignment.topRight,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: "Télécharger",
                    icon: const Icon(Icons.download_rounded, color: Colors.white, size: 28),
                    onPressed: () => downloadUrl(url),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: Colors.white, size: 28),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

String chatHm(DateTime d) =>
    '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

/// Image jointe à un message ou à une question d'entraide.
class ChatImage extends StatelessWidget {
  final String url;
  final double maxHeight;
  const ChatImage({super.key, required this.url, this.maxHeight = 220});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => openImageViewer(context, url),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: CoverImage(
            url: url,
            cacheWidth: 720,
            fallback: Container(
              height: 120,
              color: Colors.black12,
              alignment: Alignment.center,
              child: const Icon(Icons.broken_image_rounded),
            ),
          ),
        ),
      ),
    );
  }
}

/// Bulle de message (messages privés, réponses d'entraide).
class ChatBubble extends StatelessWidget {
  final bool mine;
  final String pseudo;
  final String text;
  final DateTime? time;
  final String type; // text | file | image
  final String fileUrl;
  final String fileName;
  final VoidCallback? onLongPress;

  /// Citation d'un message (réponse ciblée) : {pseudo, text}.
  final Map? replyTo;

  /// Accusés de lecture : null = aucun ; false = envoyé (gris) ; true = lu (coloré).
  final bool? read;

  /// Pastille « en ligne » devant le pseudo.
  final Widget? namePrefix;

  const ChatBubble({
    super.key,
    required this.mine,
    required this.pseudo,
    required this.text,
    required this.time,
    this.type = 'text',
    this.fileUrl = '',
    this.fileName = '',
    this.onLongPress,
    this.replyTo,
    this.read,
    this.namePrefix,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = AppColors.accent(context);
    final fg = mine ? Colors.white : theme.textTheme.bodyLarge?.color;

    Widget? attachment;
    if (type == 'image' && fileUrl.isNotEmpty) {
      attachment = Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: SizedBox(
          width: 220,
          child: Stack(
            children: [
              ChatImage(url: fileUrl),
              Positioned(
                right: 6,
                bottom: 6,
                child: GestureDetector(
                  onTap: () => downloadUrl(fileUrl),
                  child: Container(
                    padding: const EdgeInsets.all(5),
                    decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                    child: const Icon(Icons.download_rounded, size: 18, color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    } else if (type == 'file' && fileUrl.isNotEmpty) {
      attachment = Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => DocumentViewerPage(
                url: fileUrl,
                title: fileName.isEmpty ? 'Fichier' : fileName,
              ),
            ),
          ),
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: (mine ? Colors.white : accent).withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(fileIconFor(fileUrl), color: fg),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    fileName.isEmpty ? 'Fichier' : fileName,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: fg, fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(width: 4),
                InkWell(
                  onTap: () => downloadUrl(fileUrl),
                  borderRadius: BorderRadius.circular(20),
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(Icons.download_rounded, size: 20, color: fg),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: GestureDetector(
        onLongPress: onLongPress,
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 3),
          constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
          decoration: BoxDecoration(
            color: mine ? accent : theme.cardColor,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(16),
              topRight: const Radius.circular(16),
              bottomLeft: Radius.circular(mine ? 16 : 4),
              bottomRight: Radius.circular(mine ? 4 : 16),
            ),
            boxShadow: const [
              BoxShadow(color: Colors.black12, blurRadius: 3, offset: Offset(0, 1)),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!mine && pseudo.isNotEmpty)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (namePrefix != null) namePrefix!,
                    Flexible(
                      child: Text(
                        pseudo,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: accent,
                        ),
                      ),
                    ),
                  ],
                ),
              if (replyTo != null)
                ReplyQuote(
                  pseudo: '${replyTo!['pseudo'] ?? ''}',
                  text: '${replyTo!['text'] ?? ''}',
                  onAccent: mine,
                ),
              if (attachment != null) attachment,
              if (text.isNotEmpty)
                Text(text, style: TextStyle(fontSize: 15, color: fg)),
              const SizedBox(height: 2),
              Align(
                alignment: Alignment.centerRight,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      time == null ? '…' : chatHm(time!),
                      style: TextStyle(
                        fontSize: 10.5,
                        color: mine ? Colors.white70 : theme.textTheme.bodyMedium?.color,
                      ),
                    ),
                    if (mine && read != null) ...[
                      const SizedBox(width: 4),
                      Icon(
                        Icons.done_all_rounded,
                        size: 15,
                        color: read! ? const Color(0xFF4FC3F7) : Colors.white54,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
