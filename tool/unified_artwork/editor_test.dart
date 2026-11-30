import 'package:flutter_test/flutter_test.dart';
import 'package:voting_pro/artwork/unified_artwork.dart';

import '../../test/poster_export_test.dart' as poster;
import '../../test/project_restart_test.dart' as restart;
import '../../test/side_label_hit_test.dart' as interactions;
import '../../test/tagra_arena_test.dart' as arenas;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadUnifiedArtwork);
  poster.main();
  restart.main();
  interactions.main();
  arenas.main();
}
