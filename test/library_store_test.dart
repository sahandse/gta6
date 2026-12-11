import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:leonida_guide/data/library_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late LibraryStore store;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    store = LibraryStore(await SharedPreferences.getInstance());
    await store.load();
  });
  test('Queued changes survive app reload', () async {
    await Future.wait([
      store.toggle('favorites', 'one'),
      store.toggle('favorites', 'two'),
      store.saveNote('one', 'یادداشت فارسی'),
    ]);
    final next = LibraryStore(await SharedPreferences.getInstance());
    await next.load();
    expect(next.favorites, {'one', 'two'});
    expect(next.note('one'), 'یادداشت فارسی');
  });
  test('Backup round trip preserves settings and progress', () async {
    await store.toggle('completed', 'atlas:L1');
    await store.setting('spoilers', true);
    final backup = store.export();
    await store.toggle('completed', 'atlas:L1');
    await store.restore(backup);
    expect(store.completed, contains('atlas:L1'));
    expect(store.spoilers, isTrue);
  });
  test('Invalid imports do not overwrite saved state', () async {
    await store.toggle('favorites', 'kept');
    expect(
      () => store.restore('{"version":1,"favorites":[123]}'),
      throwsFormatException,
    );
    expect(() => store.restore('not json'), throwsFormatException);
    expect(store.favorites, {'kept'});
  });
}
