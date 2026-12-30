import '../data/models/wire.dart';
import '../l10n/app_localizations.dart';
import 'fact_words.dart';

class Approval {
  Approval(this.w, this.actor, this.f);
  final AppLocalizations w;
  final String actor;
  final Json f;
  bool get chinese => w.localeName.startsWith('zh');
  String get area => f['area'] == 'service'
      ? f.str('service').isEmpty
            ? w.cardsConnectedApps
            : f.str('service')
      : w.area(f.str('area'));
  String get title {
    if (f.str('description').isEmpty &&
        f['action'] == 'saved' &&
        f['area'] == 'service') {
      return w.cardsUseApp(actor, area);
    }
    return f.str('description').isNotEmpty && !chinese
        ? w.approvalSays(actor, action)
        : w.approvalWants(actor, action);
  }

  String? member(String a, String name) => switch (a) {
    'member_delete' => w.approvalRemoveMember(name),
    'member_create' || 'create_member' => w.approvalCreateMember(name),
    'member_update' => w.approvalUpdateMember(name),
    _ => null,
  }?.trim();
  String get action {
    if (f.str('description').isNotEmpty) return f.str('description');
    final t = f.str('target'),
        q = t.isEmpty ? '' : w.chatQuoted(t),
        a = f.str('action'),
        n = f.number('count');
    if (n == 0 && member(a, q) != null) return member(a, q)!;
    return switch (a) {
      'member_delete' => w.approvalRemoveMany('$n'),
      'changes' => w.approvalBatch('$n'),
      'save' => w.approvalSave(q),
      'edit' => w.approvalEdit(q),
      'read' => w.approvalRead(q),
      'find' => w.approvalFind(q),
      'use' => w.approvalUse(q),
      'open' => w.approvalOpen(q),
      'delete_file' => w.approvalRemoveFile(q),
      'command' => w.approvalRunCommand,
      'web_read' => w.approvalReadPage(t),
      'web_search' => w.approvalSearch(q),
      'search_flights' => w.approvalFlights(area),
      'search_hotels' => w.approvalHotels(area),
      'descriptor' => w.approvalDescriptor(q, area),
      'service' => w.approvalRun(t, area),
      'payment' => w.approvalPayment(t),
      'computer' => t.isEmpty ? w.approvalComputer : w.approvalUse(q),
      _ => _change(a, n, q),
    }.trim();
  }

  String _change(String a, int n, String q) {
    final verb = f.str('verb');
    if (verb.isEmpty) {
      return f.str('service').isEmpty
          ? w.approvalChangeSettings
          : w.approvalUse(area);
    }
    var words = n == 0 ? verb : member(a, '') ?? verb;
    if (w.localeName == 'en') {
      words = words[0].toLowerCase() + words.substring(1);
    }
    if (n > 0) return w.approvalMultiple(words, '$n');
    final label = w.fieldName(f.str('setting'));
    return [
      words,
      label.isEmpty ? q : w.chatQuoted(label),
    ].where((s) => s.isNotEmpty).join(chinese ? '' : ' ');
  }

  bool get desktop =>
      f.list('home_relative').length == 1 &&
      f.list('home_relative').first == 'Desktop';
  String get place => [
    if (f['machine'] == 'local') w.agentThisPc,
    if (f['machine'] == 'member') w.approvalMemberComputer(actor),
    if (desktop)
      w.approvalDesktop
    else if (f.list('home_relative').isNotEmpty)
      f.list('home_relative').join(' / ')
    else
      f.str('place'),
  ].where((s) => s.isNotEmpty).join(' · ');
  String label(Json row) => [
    row.str('group'),
    member(row.str('action'), '') ??
        row['name'] as String? ??
        w.fieldName(row.str('label')),
  ].where((s) => s.isNotEmpty).join(' · ');
  String value(Json row) => switch (row['value_key']) {
    'memberData' => w.approvalMemberData,
    'paymentNotice' => w.vaultCardNotice,
    'notShown' => w.approvalNotShown,
    _ => row.str('value'),
  };
  String warning(String code) => switch (code) {
    'irreversible' when f['action'] == 'member_delete' =>
      w.approvalRemoveWarning,
    'replace' when desktop => w.approvalReplaceDesktop,
    _ => w.caution(code),
  };
}
