import 'dart:convert';

typedef Json = Map<String, Object?>;
typedef Thread = ({int member, int conversation});

extension Fields on Json {
  int number(String key) => this[key] as int? ?? 0;
  String str(String key) => this[key] as String? ?? '';
  Json object(String key) => this[key] as Json? ?? const {};
  List<Object?> list(String key) => this[key] as List<Object?>? ?? const [];
  List<Json> rows(String key) =>
      list(key).whereType<Json>().toList(growable: false);
  Thread get thread => containsKey('room_id')
      ? (member: -number('room_id'), conversation: number('thread_id'))
      : (member: number('member_id'), conversation: number('conversation_id'));
}

extension ThreadFields on Thread {
  bool get group => member < 0;
  Json get params => group
      ? {'room_id': -member, if (conversation != 0) 'thread_id': conversation}
      : {
          'member_id': member,
          if (conversation != 0) 'conversation_id': conversation,
        };
  String get key => '$member/$conversation';
}

class Member {
  Member(Json data) : data = Map.unmodifiable(data), id = data['id']! as int;
  final Json data;
  final int id;
  String get name => data.str('name');
  bool named(String query) =>
      name.toLowerCase().contains(query) ||
      id == 0 && 'raphael'.contains(query);
  String get avatar => data.str('avatar');
  String get title => data.str('role');
  bool get pinned => data['pinned'] == true;
  bool get unread => data['unread'] == true;
  bool get busy =>
      !{'', 'done', 'idle', 'error'}.contains(data.str('activity'));
  Thread get thread =>
      (member: id, conversation: data.number('main_conversation_id'));
  int get time => data.number('last_at');
  String get preview => data.str('preview');
  static List<Member> read(Json result) =>
      result
          .rows('members')
          .where((m) => m['hidden'] != true)
          .map(Member.new)
          .toList()
        ..sort(
          (a, b) =>
              a.data.number('position').compareTo(b.data.number('position')),
        );
}

class Room extends Member {
  Room(super.data);
  List<int> get ids => data.list('member_ids').whereType<int>().toList();
  @override
  Thread get thread =>
      (member: -id, conversation: data.number('root_thread_id'));
  static List<Room> readList(Json reply) =>
      reply.rows('rooms').map(Room.new).toList();
}

class Turn {
  Turn(Json data) : data = Map.unmodifiable(data), id = data['id']! as int;
  final Json data;
  final int id;
  Thread get thread => data.thread;
  int get created => data.number(thread.group ? 'created' : 'created_at_ms');
  String get question => data.str('question');
  String get text => data.str('text');
  List<Json> get messages => data.rows('messages');
  List<Json> get cards => [
    for (final key in ['owner_questions', 'permissions', 'drafts', 'cards'])
      ...data.rows(key),
  ];
  bool get active =>
      {'running', 'confirm', 'queued'}.contains(data.str('status'));
  Json? get step =>
      messages.where((m) => m['kind'] == 'progress').lastOrNull ??
      data.rows('steps').lastOrNull;
  String get searchable =>
      [question, text, ...messages.map((m) => m.str('text'))].join(' ');
  static List<Turn> read(Json result) =>
      result.rows('turns').map(Turn.new).toList();
}

class Change {
  Change(Json event)
    : method = event['method']! as String,
      params = event.object('params');
  final String method;
  final Json params;
}

class LinkError implements Exception {
  const LinkError(this.code);
  final String code;
  bool get transient => const {'offline', 'truncated'}.contains(code);
  @override
  String toString() => 'LinkError($code)';
}

Json decodeObject(String value) => jsonDecode(value) as Json? ?? const {};
