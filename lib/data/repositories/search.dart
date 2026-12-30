part of 'phone_repository.dart';

extension SearchIndex on PhoneRepository {
  Stream<(List<Turn>, List<Json>)> matches(String query) async* {
    yield (await search(query), <Json>[]);
    int? offset;
    while (online) {
      final page = await _read('messages.search', {
        'query': query,
        'offset': ?offset,
      });
      yield (
        [
          for (final row in page.rows('hits'))
            if (row['kind'] == 'room' || row['kind'] == 'private')
              Turn({
                ...row,
                'id': row.number(
                  row['kind'] == 'room' ? 'message_id' : 'turn_id',
                ),
              }),
        ],
        page
            .rows('hits')
            .where((r) => r['kind'] == 'file' || r['kind'] == 'routine')
            .toList(),
      );
      final next = page.number('next_offset');
      if (next <= (offset ?? 0)) break;
      offset = next;
    }
  }
}
