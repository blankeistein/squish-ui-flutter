import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:squish_ui/squish_ui.dart';

import 'form.dart';

/// Talking to someone.
const chatParts = [PageTitle('Chat'), _Chat()];

class _Chat extends StatefulWidget {
  const _Chat();

  @override
  State<_Chat> createState() => _ChatState();
}

class _ChatState extends State<_Chat> {
  static const _answers = ['Coming!', 'Half past three'];

  String? _answer;
  bool _typing = false;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _say(String? text) {
    _timer?.cancel();
    setState(() {
      _answer = text;
      _typing = text != null;
    });
    if (text == null) return;
    _timer = Timer(
      const Duration(seconds: 2),
      () => setState(() => _typing = false),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = SquishTheme.of(context).colors;
    const budi = SquishAvatar(name: 'Budi Santoso');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        const SquishSeparator(label: 'Today'),
        SquishMessage(
          avatar: budi,
          name: 'Budi',
          footer: '14:52',
          children: [
            const SquishBubble(child: Text('The mangoes are ripe!')),
            SquishBubble(
              reactions: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 4,
                children: [
                  Icon(Icons.favorite_rounded, color: colors.destructive.color),
                  const Text('2'),
                ],
              ),
              child: const Text(
                'Shall we make juice at three? I also have ice.',
              ),
            ),
          ],
        ),
        if (_answer case final answer?)
          SquishMessage(
            mine: true,
            footer: '14:53',
            children: [SquishBubble(child: Text(answer))],
          )
        else
          Column(
            spacing: 10,
            children: [
              for (final answer in _answers)
                SquishBubble(
                  mine: true,
                  onPressed: () => _say(answer),
                  child: Text(answer),
                ),
            ],
          ),
        if (_answer != null)
          SquishMessage(
            avatar: budi,
            children: [
              if (_typing)
                const SquishTypingBubble()
              else
                const SquishBubble(child: Text('Great, see you then!')),
            ],
          ),
        if (_answer != null && !_typing)
          Center(
            child: SquishButton(
              size: SquishButtonSize.small,
              variant: SquishButtonVariant.outline,
              onPressed: () => _say(null),
              child: const Text('Start again'),
            ),
          ),
      ],
    );
  }
}
