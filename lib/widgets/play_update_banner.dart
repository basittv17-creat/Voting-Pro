import 'package:flutter/material.dart';

import '../app_language.dart';
import '../services/play_update.dart';

/// Small and dismissible; never blocks the existing poster tools.
class PlayUpdateBanner extends StatelessWidget {
  const PlayUpdateBanner({
    super.key,
    required this.controller,
    required this.onUpdate,
  });

  final PlayUpdateController controller;
  final VoidCallback onUpdate;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final info = controller.info;
          if (!info.visible) return const SizedBox.shrink();
          final status = info.status;
          final title = switch (status) {
            PlayUpdateStatus.downloaded => 'Update ready to install',
            PlayUpdateStatus.pending ||
            PlayUpdateStatus.downloading => 'Downloading update…',
            PlayUpdateStatus.installing => 'Installing update…',
            PlayUpdateStatus.failed ||
            PlayUpdateStatus.canceled => 'Update not completed',
            _ => 'New update available',
          };
          const gold = Color(0xFFFFD84D);
          if (controller.minimized) {
            return Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton.icon(
                key: const ValueKey('play-update-minimized'),
                onPressed: () => controller.setMinimized(false),
                icon: const Icon(Icons.system_update_alt, size: 17),
                label: Text(AppLanguage.tr(title)),
                style: TextButton.styleFrom(foregroundColor: gold),
              ),
            );
          }
          return Directionality(
            textDirection: AppLanguage.direction,
            child: Semantics(
              liveRegion: true,
              child: Container(
                key: const ValueKey('play-update-banner'),
                margin: const EdgeInsets.fromLTRB(14, 0, 14, 6),
                padding: const EdgeInsets.fromLTRB(10, 3, 5, 3),
                decoration: BoxDecoration(
                  color: const Color(0xFF182538),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFF66552A)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.system_update, color: gold, size: 21),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        AppLanguage.tr(title),
                        style: const TextStyle(color: gold, fontSize: 13),
                      ),
                    ),
                    if (info.inProgress || controller.acting)
                      const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    else
                      Flexible(
                        child: TextButton(
                          key: const ValueKey('play-update-action'),
                          onPressed: onUpdate,
                          style: TextButton.styleFrom(foregroundColor: gold),
                          child: Text(
                            AppLanguage.tr(
                              status == PlayUpdateStatus.downloaded
                                  ? 'Install & restart'
                                  : status == PlayUpdateStatus.storeOnly
                                      ? 'Google Play'
                                      : 'Update',
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    IconButton(
                      key: const ValueKey('play-update-later'),
                      tooltip: AppLanguage.tr('Minimize update'),
                      onPressed: () => controller.setMinimized(true),
                      icon: const Icon(Icons.remove, size: 20),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
}
