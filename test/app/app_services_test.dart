import 'package:flutter_test/flutter_test.dart';
import 'package:hypomnema/features/goals/data/tracking_entry_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../helpers/app_services.dart';
import '../helpers/fake_tracking_entry_repository.dart';

void main() {
  testWidgets(
    'Given TestAppServices with a tracking entry repository, when context is read, then that repository is supplied',
    (tester) async {
      final tracking = FakeTrackingEntryRepository();
      await tester.pumpWidget(
        TestAppServices(
          trackingEntries: tracking,
          child: const SizedBox(key: Key('probe')),
        ),
      );

      final fromContext = tester
          .element(find.byKey(const Key('probe')))
          .read<TrackingEntryRepository>();

      expect(identical(tracking, fromContext), isTrue);
    },
  );
}
