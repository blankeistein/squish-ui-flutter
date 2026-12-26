import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:squish_ui/squish_ui.dart';

import 'form.dart';
import 'kitchen.dart';

/// Talking to someone.
const chatParts = [
  PageTitle('Chat'),
  _Chat(),
  PageTitle('Message list'),
  _Conversation(),
  PageTitle('Sidebar'),
  _Kitchen(),
];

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

class _Conversation extends StatefulWidget {
  const _Conversation();

  @override
  State<_Conversation> createState() => _ConversationState();
}

class _ConversationState extends State<_Conversation> {
  final _list = SquishMessageListController();
  final _text = TextEditingController();
  Timer? _timer;

  final _messages = [
    (mine: false, text: 'Who takes the tent?'),
    (mine: true, text: 'Me. It fits four.'),
    (mine: false, text: 'Then I bring the stove and something to eat.'),
    (mine: true, text: 'Not the soup from last time, please.'),
    (mine: false, text: 'That was one time!'),
    (mine: false, text: 'Fine. Noodles, eggs and a lot of chilli.'),
    (mine: true, text: 'Now we are talking.'),
    (mine: false, text: 'The train leaves at 7:10. Will you wake up?'),
  ];

  @override
  void dispose() {
    _timer?.cancel();
    _text.dispose();
    super.dispose();
  }

  void _add({required bool mine, required String text}) =>
      setState(() => _messages.add((mine: mine, text: text)));

  void _send() {
    final text = _text.text.trim();
    if (text.isEmpty) return;
    _text.clear();
    _add(mine: true, text: text);
    _list.toEnd();
  }

  /// Long enough to scroll up first.
  void _later() {
    _timer?.cancel();
    _timer = Timer(
      const Duration(seconds: 2),
      () => _add(mine: false, text: 'By the way, it may rain.'),
    );
  }

  @override
  Widget build(BuildContext context) => SquishCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        SizedBox(
          height: 360,
          child: SquishMessageList(
            controller: _list,
            padding: EdgeInsets.zero,
            children: [
              for (final (i, message) in _messages.indexed)
                SquishMessage(
                  key: ValueKey(i),
                  mine: message.mine,
                  children: [SquishBubble(child: Text(message.text))],
                ),
            ],
          ),
        ),
        SquishInput(
          controller: _text,
          placeholder: 'Write a message',
          textInputAction: TextInputAction.send,
          onSubmitted: (_) => _send(),
        ),
        SquishButton(
          variant: SquishButtonVariant.outline,
          onPressed: _later,
          child: const Text('Get one in 2 seconds'),
        ),
      ],
    ),
  );
}

class _Kitchen extends StatelessWidget {
  const _Kitchen();

  @override
  Widget build(BuildContext context) => SquishCard(
    title: const Text('It needs a whole screen'),
    description: const Text('A drawer on a phone, a bar on a tablet.'),
    footer: SquishButton(
      onPressed: () => Navigator.push(
        context,
        MaterialPageRoute<void>(builder: (_) => const KitchenPage()),
      ),
      child: const Text('Open the kitchen'),
    ),
  );
}
