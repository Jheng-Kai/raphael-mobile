import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/labels.dart';
import '../../app/lucide.dart';
import '../../app/theme.dart';
import '../../data/models/wire.dart';
import '../../data/repositories/phone_repository.dart';
import '../conversation/conversation.dart';
import '../core/connection_line.dart';
import '../core/face.dart';
import '../core/float_button.dart';
import '../core/sheet_bar.dart';
import '../core/wait.dart';
import '../settings/settings.dart';
import '../tasks/tasks_page.dart';
import '../settings/owner_face.dart';
import '../groups/group_editor.dart';
import 'home_model.dart';
import 'member_row.dart';
import 'new_member.dart';
import 'search.dart';
import 'search_model.dart';
import 'routine_editor.dart';

class Home extends StatelessWidget {
  const Home({super.key});
  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (context) => HomeModel(context.read()),
    child: Consumer<HomeModel>(
      builder: (context, m, _) {
        final w = context.words;
        void open(Widget view) => Navigator.push<void>(
          context,
          MaterialPageRoute(builder: (_) => view),
        );
        Future<void> search() async {
          final hit = await showPanel<Hit>(
            context,
            const Search(),
            expandWithKeyboard: true,
          );
          if (hit == null || !context.mounted) return;
          if (hit.kind == SearchFilter.routines) {
            open(RoutineEditor(hit.member, routine: hit.resource));
          } else {
            open(Conversation(hit.member, focus: hit.turn));
          }
        }

        Future<void> add(BuildContext anchor) async {
          final box = anchor.findRenderObject()! as RenderBox;
          final point = box.localToGlobal(Offset.zero);
          final choice = await showMenu<bool>(
            context: context,
            position: RelativeRect.fromLTRB(point.dx - 190, point.dy, 8, 0),
            constraints: const BoxConstraints.tightFor(width: 250),
            items: [
              PopupMenuItem(value: false, child: Text(w.newMember)),
              PopupMenuItem(value: true, child: Text(w.newGroup)),
            ],
          );
          if (choice == null || !context.mounted) return;
          if (!choice) {
            final created = await showPanel<Member>(
              context,
              const NewMember(),
              fullHeight: true,
            );
            if (created != null && context.mounted) {
              open(Conversation(created));
            }
            return;
          }
          final room = await showPanel<Room>(context, const GroupEditor());
          if (room != null && context.mounted) open(Conversation(room));
        }

        void read(Member person) {
          final target = m.repo.notice(person);
          open(Conversation(person, replies: target));
        }

        Widget pinned(Member member) => InkWell(
          borderRadius: radius,
          onTap: () => read(member),
          child: SizedBox(
            width: (MediaQuery.sizeOf(context).width - 20) / 3,
            child: Column(
              children: [
                Face(member, size: 80, moving: member.busy),
                Text(
                  context.words.nameOf(member),
                  style: context.type.bodySmall?.copyWith(
                    color: context.colors.onSurface,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                ),
                if (m.repo.notice(member) != null ||
                    member.data['waiting'] == true)
                  Icon(
                    Lucide.waiting,
                    semanticLabel: w.membersWaitingShort,
                    size: 18,
                  )
                else if (member.unread)
                  Semantics(
                    label: w.unread,
                    child: Icon(Icons.circle, size: 9, color: member.fill),
                  ),
              ],
            ),
          ),
        );
        final items = m.members;
        return Scaffold(
          extendBodyBehindAppBar: true,
          appBar: fadeBar(context, [
            FloatButton(
              w.settings,
              OwnerFace(
                m.repo.shared.str('owner_name'),
                m.repo.shared.str('owner_photo'),
                size: 38,
              ),
              () => showPanel<void>(context, const Settings()),
            ),
            const Spacer(),
            FloatButton(
              w.tasksTasks,
              Badge(
                isLabelVisible:
                    m.repo.overview.object('counts').number('waiting') > 0,
                child: const Icon(Lucide.tasks, size: 22),
              ),
              () => open(const TasksPage()),
            ),
            const SizedBox(width: gap),
            FloatButton(w.search, const Icon(Lucide.search), () => search()),
            const SizedBox(width: gap),
            Builder(
              builder: (anchor) => FloatButton(
                w.add,
                const Icon(Lucide.add, size: 26),
                () => add(anchor),
              ),
            ),
          ]),
          body: m.loading
              ? const Wait()
              : CustomScrollView(
                  slivers: [
                    const SliverSafeArea(
                      bottom: false,
                      sliver: SliverToBoxAdapter(child: ConnectionLine()),
                    ),
                    if (m.pinned.isNotEmpty)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 24, bottom: 18),
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: m.pinned.map(pinned).toList(),
                            ),
                          ),
                        ),
                      ),
                    SliverSafeArea(
                      top: false,
                      sliver: SliverList.builder(
                        itemCount: items.length,
                        itemBuilder: (context, index) => MemberRow(
                          items[index],
                          () => read(items[index]),
                          waiting:
                              m.repo.notice(items[index]) != null ||
                              items[index].data['waiting'] == true,
                        ),
                      ),
                    ),
                  ],
                ),
        );
      },
    ),
  );
}
