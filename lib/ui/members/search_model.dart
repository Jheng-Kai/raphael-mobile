import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../data/models/wire.dart';
import '../../data/repositories/phone_repository.dart';
import '../core/screen_model.dart';

enum SearchFilter { all, messages, members, groups, files, routines }

typedef Hit = ({Member member, Turn? turn, Json? resource, SearchFilter kind});

class SearchModel extends ScreenModel {
  SearchModel(super.repo);
  final field = TextEditingController();
  String query = '';
  SearchFilter filter = SearchFilter.all;
  void choose(SearchFilter value) {
    filter = value;
    refresh();
  }

  bool permits(SearchFilter kind) =>
      query.isNotEmpty && (filter == SearchFilter.all || filter == kind);
  int _revision = 0;
  late int _cacheRevision = repo.cacheRevision;
  @override
  void refresh() {
    if (_cacheRevision != repo.cacheRevision && query.isNotEmpty) {
      _cacheRevision = repo.cacheRevision;
      unawaited(search(query));
      return;
    }
    super.refresh();
  }

  bool loading = false;
  final _resources = <Json>[];
  final _stored = <Turn>[];
  Future<void> search(String text) async {
    final rev = ++_revision;
    query = text.trim().toLowerCase();
    _stored.clear();
    _resources.clear();
    loading = query.isNotEmpty;
    refresh();
    if (!loading) return;
    try {
      await for (final page in repo.matches(query)) {
        if (rev != _revision) return;
        _stored.addAll(page.$1);
        _resources.addAll(page.$2);
        refresh();
      }
    } on LinkError {
      if (rev == _revision) failed = true;
    } finally {
      if (rev == _revision) {
        loading = false;
        refresh();
      }
    }
  }

  @override
  void dispose() {
    _revision = -1;
    field.dispose();
    super.dispose();
  }

  bool contains(String s) => s.toLowerCase().contains(query);
  Iterable<Member> get matches => [
    ...repo.members,
    ...repo.rooms,
  ].where((m) => m.named(query) || contains(m.title));
  Iterable<(Member, Turn)> get messages sync* {
    if (query.isEmpty) return;
    final seen = <(bool, int)>{};
    for (final t in [
      ...repo.history.values
          .expand((e) => e)
          .where((t) => contains(t.searchable))
          .toList()
          .reversed,
      ..._stored,
    ]) {
      final group = t.thread.group;
      final m = group
          ? repo.room(-t.thread.member)
          : repo.member(t.thread.member);
      if (m != null && repo.available(t.thread) && seen.add((group, t.id))) {
        yield (m, t);
      }
    }
  }

  Iterable<Hit> get results sync* {
    if (query.isEmpty) return;
    for (final m in matches) {
      final kind = m is Room ? SearchFilter.groups : SearchFilter.members;
      if (permits(kind)) {
        yield (member: m, turn: null, resource: null, kind: kind);
      }
    }
    if (permits(SearchFilter.messages)) {
      for (final (m, t) in messages) {
        yield (member: m, turn: t, resource: null, kind: SearchFilter.messages);
      }
    }
    final seen = <(int, SearchFilter, Object?)>{};
    for (final row in _resources) {
      final person = repo.member(row.number('member_id'));
      final type = row.str('kind');
      final kind = type == 'file' ? SearchFilter.files : SearchFilter.routines;
      final item = row.object(type);
      if (person != null &&
          permits(kind) &&
          seen.add((person.id, kind, item['id']))) {
        yield (member: person, turn: null, resource: item, kind: kind);
      }
    }
    for (final m in repo.members) {
      final info = repo.profiles[m.id] ?? {};
      for (final kind in [SearchFilter.files, SearchFilter.routines]) {
        if (!permits(kind)) continue;
        for (final item in info.rows(kind.name)) {
          final words = [
            item.str('name'),
            item.str('title'),
            item.str('prompt'),
          ];
          if (words.any(contains) && seen.add((m.id, kind, item['id']))) {
            yield (member: m, turn: null, resource: item, kind: kind);
          }
        }
      }
    }
  }
}
