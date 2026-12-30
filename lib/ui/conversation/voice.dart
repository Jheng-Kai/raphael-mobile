part of 'conversation_model.dart';

extension Voice on ConversationModel {
  Future<void> dictate() async {
    if (!repo.online || _capture != null || recording) return;
    final session = _capture = Dictation(repo);
    problem = null;
    _show();
    try {
      final mic = _mic ??= Microphone();
      if (!await mic.permission()) throw const LinkError('permission');
      if (session != _capture) return;
      await session.begin();
      if (session != _capture) return;
      final samples = await mic.start();
      if (session != _capture) {
        await mic.cancel();
        return;
      }
      _samples = samples.listen((bytes) {
        if (session != _capture) return;
        session.add(bytes);
        if (session.full) unawaited(finishVoice());
      }, onError: (Object e) => unawaited(cancelVoice('failed')));
      recording = true;
      _interruptions = mic.interruptions.listen(
        (_) => unawaited(finishVoice()),
      );
      if (!repo.foreground) {
        await finishVoice();
        return;
      }
      seconds = 0;
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (session.failure != null) {
          unawaited(cancelVoice('failed'));
          return;
        }
        seconds++;
        _show();
      });
      _show();
    } catch (e) {
      if (session == _capture) {
        await cancelVoice(e is LinkError ? e.code : 'failed');
      }
    }
  }

  Future<void> finishVoice() async {
    final session = _capture;
    if (session == null || !recording) return;
    recording = false;
    _timer?.cancel();
    _show();
    try {
      final interrupts = _interruptions;
      _interruptions = null;
      final stop = _mic!.stop();
      await interrupts?.cancel();
      await stop;
      await _samples?.cancel();
      _samples = null;
      if (session != _capture) return;
      if (!repo.online) {
        _finishing = true;
        return;
      }
      await _transcript(session);
    } catch (e) {
      if (session == _capture) {
        await cancelVoice(e is LinkError ? e.code : 'failed');
      }
    }
  }

  Future<void> _transcript(Dictation session) async {
    _finishing = false;
    _timer?.cancel();
    try {
      final words = await session.finish();
      if (session != _capture || closed) return;
      _capture = null;
      input.value = TextEditingValue(
        text: words,
        selection: TextSelection.collapsed(offset: words.length),
      );
      _show();
    } on LinkError catch (e) {
      if (session != _capture) return;
      if (!e.transient) {
        await cancelVoice(e.code);
        return;
      }
      _finishing = true;
      if (repo.online) {
        _timer = Timer(const Duration(seconds: 1), () {
          if (_finishing && session == _capture && repo.online) {
            unawaited(_transcript(session));
          }
        });
      }
    } catch (e) {
      if (session == _capture) {
        await cancelVoice(e is LinkError ? e.code : 'failed');
      }
    }
  }

  void _connectionChanged() {
    final session = _capture;
    if (session == null) return;
    if (!repo.paired || !repo.available(thread)) {
      unawaited(cancelVoice());
      return;
    }
    if (recording && !repo.foreground) unawaited(finishVoice());
    if (!repo.online) {
      session.disconnected();
      return;
    }
    if (_finishing) {
      unawaited(_transcript(session));
    }
  }

  Future<void> cancelVoice([String? reason]) async {
    final session = _capture, stream = _samples;
    _timer?.cancel();
    _samples = null;
    _capture = null;
    final interrupts = _interruptions;
    _interruptions = null;
    final active = recording;
    recording = _finishing = false;
    problem = reason;
    _show();
    await Future.wait<void>([
      ?session?.cancel(),
      ?stream?.cancel(),
      ?interrupts?.cancel(),
      if (active) ?_mic?.cancel(),
    ]);
  }
}
