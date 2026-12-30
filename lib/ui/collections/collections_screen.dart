import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/collection_providers.dart';
import '../backup/backup_screen.dart';
import '../onboarding/walkthrough_screen.dart';
import '../theme/doodle_decoration.dart';
import '../theme/leaf_decoration.dart';
import '../theme/soft_box.dart';
import '../theme/soft_content.dart';
import 'collection_detail_screen.dart';
import 'widgets/collection_tile.dart';
import 'widgets/create_collection_sheet.dart';

class CollectionsScreen extends ConsumerWidget {
  const CollectionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final collectionsAsync = ref.watch(allCollectionsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text('Collections', overflow: TextOverflow.ellipsis),
            ),
            SizedBox(width: 8),
            LeafDecoration(size: 24),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.help_outline),
            tooltip: 'How it works',
            onPressed: () => WalkthroughScreen.show(context),
          ),
          IconButton(
            icon: const Icon(Icons.backup_outlined),
            tooltip: 'Backup and restore',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const BackupScreen()),
            ),
          ),
        ],
      ),
      body: collectionsAsync.when(
        data: (collections) {
          if (collections.isEmpty) {
            return const Center(child: Text('No collections yet'));
          }
          return Stack(
            children: [
              // Peeks out from behind the boxes at the right edge.
              const Positioned(
                right: -14,
                top: 24,
                child: LeafDecoration(size: 40, angleDegrees: -25),
              ),
              const Positioned(
                left: -12,
                top: 200,
                child: DoodleDecoration(
                  Doodle.heart,
                  size: 34,
                  angleDegrees: 15,
                ),
              ),
              SoftContent(
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  itemCount: collections.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final collection = collections[index];
                    return SoftBox(
                      key: Key('collectionBox_${collection.id}'),
                      index: index,
                      child: CollectionTile(
                        collection: collection,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => CollectionDetailScreen(
                              collectionId: collection.id,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Center(child: Text('Error: $error')),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => showCreateCollectionSheet(context, ref),
        tooltip: 'New collection',
        child: const Icon(Icons.add),
      ),
    );
  }
}
