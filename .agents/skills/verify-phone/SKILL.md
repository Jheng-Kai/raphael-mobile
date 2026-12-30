---
name: verify-phone
description: Verify the phone app - which check covers what, how to run the simulator journey, draw the screens and try a build on a phone. Use after a change to a screen, the link, the cache or native code, or when reproducing a problem on a phone.
---

# Verify the phone app

1. `node tool/verify.mjs`, and `android` or `ios` when the change calls for it (AGENTS.md).
2. Read the [feature map](features.md) for the part that changed.
3. Draw the screens when they changed: `flutter test test/ui/screens_test.dart --dart-define=PICTURES=build/pictures`
   writes light and dark pictures in English and Traditional Chinese, with a fixed clock and synthetic members.
4. Try it on a phone. The scanner, the microphone, mobile data, the background, the screen reader and frame pacing
   have no other check.

`python3 integration_test/run.py [device]` runs the journey alone, against a synthetic computer on this machine:
pairing, private and group messages, decisions, search, reactions, routines, a new member, watching and controlling a
desktop, the profile in both directions, a model, an idea, reconnecting and revocation. Without a device it starts an
iPhone simulator.

A result names the check, its exit and the device. A check that did not run is reported as not run.
