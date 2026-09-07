import 'package:app/features/architect_workspace/data/design_submission_journal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test(
    'retry after repository recreation reuses the committed draft identity',
    () async {
      SharedPreferences.setMockInitialValues({});
      final preferences = await SharedPreferences.getInstance();
      final first = DesignSubmissionJournal(preferences);
      final id = await first.reserve(
        'owner',
        'photos and fields',
        () => 'draft-1',
      );
      final committed = <String>{id};
      // Simulate a lost acknowledgement and a recreated repository after restart.
      final retry = DesignSubmissionJournal(preferences);
      committed.add(
        await retry.reserve('owner', 'photos and fields', () => 'draft-2'),
      );
      expect(committed, {'draft-1'});
      expect(
        await retry.reserve('other-owner', 'photos and fields', () => 'other'),
        'other',
      );
      await retry.complete('owner', 'photos and fields');
      expect(
        await retry.reserve('owner', 'photos and fields', () => 'new-intent'),
        'new-intent',
      );
    },
  );
}
