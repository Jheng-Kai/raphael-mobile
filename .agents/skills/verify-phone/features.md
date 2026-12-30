# Feature map

R-MOBILE-01 to R-MOBILE-19 in the [product rules](../../product/RULES.md) hold what each part must keep.

## Ways through the app

| Part | How to reach it |
| --- | --- |
| Pairing | On the computer open Phone in its settings, turn access on and choose to pair. On the phone scan or paste the code, then approve the phone on the computer. |
| Conversations | The first page lists members and groups. Its round buttons open settings, search and the menu for something new. |
| New member or group | Pick a suggestion, or enter a name, role and look. A group keeps its lead and needs two members. |
| Profile | The name at the top opens the member, or the group and its participants. It holds the photo or slime, instructions, model, skills, delivered files, routines and side chats. Raphael's own page has no name, photo or look to edit. |
| Routines | Open one from the profile to edit, pause or run it. |
| Message | Type, `@` for a participant, add a file, or dictate and read the text before sending. The member's model and thinking level open from the composer. Hold a message to react, quote, copy, reply in a thread or start a side chat. |
| Unread | Hold a private message to mark the member unread, or a group message to mark the group unread. Scroll up for the jump to the newest. |
| Cards | A single choice answers at once. A permission shows the whole action. A card the phone does not know offers the computer. |
| Search | Members, groups, messages, files and routines. A message opens around the hit. |
| Files | Tap for a preview in the app or the share sheet of the system. |
| Tasks | The checklist opens ideas and tasks. Start, skip, like or dismiss an idea. A task shows its steps, decisions, results and conversation. |
| The computer | A chat whose member has a screen shows the computer button. Watch, zoom and pan. Take control from the menu, use the picture as a trackpad, the keyboard button to type and the menu to paste. |
| Settings | Language, appearance, licenses, the paired computer, haptics, the version and unpairing. The account picture opens the shared profile, time zone, prediction, memory and speech languages. |

## What to watch for

- A retry reuses the first request identifier. Approvals never go into the outbox.
- The computer decides when a pairing or a card expires, and can settle a card before a tap arrives.
- Reconnecting closes the old listeners first. A slow upload holds back no event and marks nothing read.
- After removal even cached data is gone. A removed conversation takes its unsent messages and their files with it.
- When the phone and the computer are of versions that cannot speak to each other, the connection line asks for an
  update and the phone tries again by itself.
- Dictation ends by itself at the longest recording the computer takes.
- The computer can change its relay while the phone sleeps. A network change is not the app going to the background.
- A room's address is stored apart from member IDs, and a reply uses the thread ID the computer returned.
- The first unread message comes from the computer. A mark set by hand can have no place in the chat.
- A permission whose words were masked or cut is shown but cannot be answered.
- The first message may create the conversation: its returned ID is bound before the turn is looked up.
- Task conversations belong to member zero. A side chat has its own ID.
- Settings events carry no values: the phone reads the snapshot again.
- Pictures of a screen are never saved or logged.
- Dictation checks its place again after a reconnect and starts over only when the computer asks.
