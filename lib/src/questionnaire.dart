import 'package:flutter/services.dart' show TextInputAction;
import 'package:flutter/widgets.dart';

import 'button.dart';
import 'choice_card.dart';
import 'field.dart';
import 'glyph.dart';
import 'input.dart';
import 'option.dart';
import 'press.dart';
import 'progress.dart';
import 'radio_cards.dart';
import 'theme.dart';

/// One of the questions of a [SquishQuestionnaire].
@immutable
class SquishQuestion {
  /// Creates a question with answers to choose from.
  const SquishQuestion({
    required this.id,
    required this.title,
    this.description,
    required List<SquishOption<String>> this.options,
    this.multiple = false,
    this.required = true,
    this.check,
  }) : placeholder = null,
       keyboardType = null;

  /// Creates a question that is answered in someone's own words.
  const SquishQuestion.text({
    required this.id,
    required this.title,
    this.description,
    this.placeholder,
    this.keyboardType,
    this.required = true,
    this.check,
  }) : options = null,
       multiple = false;

  /// Where the answer goes. No two questions have the same one.
  final String id;

  /// The question.
  final String title;

  /// Small text below the [title].
  final String? description;

  /// The answers, or null for [SquishQuestion.text].
  final List<SquishOption<String>>? options;

  /// Whether more than one answer can be chosen.
  final bool multiple;

  /// Whether it needs an answer. There is a key to skip it when it does not.
  final bool required;

  /// Says what is wrong with an answer, or null when it is good. For a quiz, or
  /// for something like an email address.
  final String? Function(List<String> answer)? check;

  /// In the field while it is empty, for [SquishQuestion.text].
  final String? placeholder;

  /// Which keyboard a phone shows, for [SquishQuestion.text].
  final TextInputType? keyboardType;
}

/// What someone answered: the chosen values, or what they wrote, by
/// [SquishQuestion.id]. The list is empty for a question that was skipped.
typedef SquishAnswers = Map<String, List<String>>;

/// Asks one question at a time, for a quiz or for the first steps in an app.
///
/// ```dart
/// SquishQuestionnaire(
///   questions: const [
///     SquishQuestion(
///       id: 'goal',
///       title: 'What do you want to cook?',
///       options: [
///         SquishOption(value: 'fast', label: 'Quick dinners'),
///         SquishOption(value: 'baking', label: 'Bread and cakes'),
///       ],
///     ),
///     SquishQuestion.text(id: 'name', title: 'What is your name?'),
///   ],
///   onDone: (answers) => save(answers['goal']!.first),
/// )
/// ```
class SquishQuestionnaire extends StatefulWidget {
  /// Creates a questionnaire.
  const SquishQuestionnaire({
    super.key,
    required this.questions,
    required this.onDone,
    this.answers = const {},
    this.onChanged,
    this.doneLabel,
    this.expand = false,
  });

  /// The questions. You can add or leave out later ones in [onChanged].
  final List<SquishQuestion> questions;

  /// Called with all answers after the last question.
  final ValueChanged<SquishAnswers> onDone;

  /// The answers to start with.
  final SquishAnswers answers;

  /// Called with the answers so far, for every change.
  final ValueChanged<SquishAnswers>? onChanged;

  /// On the button of the last question. "Done" by default.
  final String? doneLabel;

  /// Whether to be as high as there is room. Then a long question scrolls, and the
  /// buttons stay at the bottom.
  final bool expand;

  @override
  State<SquishQuestionnaire> createState() => _SquishQuestionnaireState();
}

class _SquishQuestionnaireState extends State<SquishQuestionnaire> {
  late final SquishAnswers _answers = {
    for (final MapEntry(:key, :value) in widget.answers.entries)
      key: [...value],
  };
  final _texts = <String, TextEditingController>{};

  int _index = 0;
  String? _error;

  /// Whether the last move was to an earlier question.
  bool _back = false;

  @override
  void didUpdateWidget(SquishQuestionnaire oldWidget) {
    super.didUpdateWidget(oldWidget);
    final last = widget.questions.length - 1;
    if (_index > last) _index = last < 0 ? 0 : last;
  }

  @override
  void dispose() {
    for (final text in _texts.values) {
      text.dispose();
    }
    super.dispose();
  }

  SquishQuestion get _question => widget.questions[_index];

  /// The answers to the questions that are there now.
  SquishAnswers get _all => {
    for (final question in widget.questions)
      question.id: List.unmodifiable(_answers[question.id] ?? const <String>[]),
  };

  void _answer(List<String> answer) {
    setState(() {
      _answers[_question.id] = answer;
      _error = null;
    });
    widget.onChanged?.call(_all);
  }

  void _go(int step) {
    // The next question may not need the keyboard.
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _index += step;
      _error = null;
      _back = step < 0;
    });
  }

  void _next() {
    final question = _question;
    final answer = _answers[question.id] ?? const [];
    final words = SquishTheme.of(context).words;
    final error = answer.isNotEmpty
        ? question.check?.call(answer)
        : question.required
        ? question.options == null
              ? words.writeFirst
              : words.chooseFirst
        : null;
    if (error != null) {
      setState(() => _error = error);
    } else {
      _finish();
    }
  }

  void _skip() {
    _texts[_question.id]?.clear();
    _answer(const []);
    _finish();
  }

  void _finish() {
    if (_index < widget.questions.length - 1) {
      _go(1);
    } else {
      FocusManager.instance.primaryFocus?.unfocus();
      widget.onDone(_all);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.questions.isEmpty) return const SizedBox.shrink();
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final question = _question;

    final content = TweenAnimationBuilder(
      key: ValueKey(question.id),
      tween: Tween<double>(begin: 0, end: 1),
      duration: Duration(milliseconds: still ? 0 : 320),
      builder: (context, value, child) => Opacity(
        opacity: Curves.easeOut.transform(value),
        child: Transform.translate(
          offset: Offset(
            (_back ? -28 : 28) *
                (1 - const Cubic(0.34, 1.4, 0.64, 1).transform(value)) *
                (Directionality.of(context) == TextDirection.rtl ? -1 : 1),
            0,
          ),
          child: child,
        ),
      ),
      child: _content(question),
    );

    return Column(
      mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _progress(),
        const SizedBox(height: 24),
        if (widget.expand)
          Expanded(
            child: SingleChildScrollView(
              key: PageStorageKey(question.id),
              // Outlines and edges are not cut off.
              clipBehavior: Clip.none,
              child: content,
            ),
          )
        else
          content,
        const SizedBox(height: 24),
        _buttons(question),
      ],
    );
  }

  Widget _progress() {
    final theme = SquishTheme.of(context);
    final count = widget.questions.length;
    return Semantics(
      container: true,
      label:
          '${theme.words.question} ${_index + 1} ${theme.words.outOf} $count',
      child: ExcludeSemantics(
        child: Row(
          spacing: 16,
          children: [
            Expanded(child: SquishProgress(value: (_index + 1) / count)),
            Text(
              '${_index + 1} / $count',
              style: theme
                  .text(
                    size: 15,
                    lineHeight: 20,
                    weight: FontWeight.w700,
                    color: theme.colors.mutedForeground,
                  )
                  .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _content(SquishQuestion question) {
    final theme = SquishTheme.of(context);
    final answer = _answers[question.id] ?? const <String>[];
    final options = question.options;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          container: true,
          header: true,
          // Says the new question.
          liveRegion: true,
          child: Text(
            question.title,
            style: theme.text(
              size: 24,
              lineHeight: 30,
              weight: FontWeight.w800,
            ),
          ),
        ),
        if (question.description case final description?)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              description,
              style: theme.text(color: theme.colors.mutedForeground),
            ),
          ),
        const SizedBox(height: 20),
        if (options == null)
          SquishInput(
            controller: _texts[question.id] ??= TextEditingController(
              text: answer.firstOrNull,
            ),
            placeholder: question.placeholder,
            semanticLabel: question.title,
            keyboardType: question.keyboardType,
            textInputAction: TextInputAction.next,
            padding: 16,
            error: _error,
            onChanged: (text) =>
                _answer(text.trim().isEmpty ? const [] : [text.trim()]),
            onSubmitted: (_) => _next(),
          )
        else if (question.multiple)
          _checks(question, options, answer)
        else
          SquishRadioCards(
            value: answer.firstOrNull,
            onChanged: (value) => _answer([value]),
            options: options,
            semanticLabel: question.title,
            error: _error,
          ),
      ],
    );
  }

  Widget _checks(
    SquishQuestion question,
    List<SquishOption<String>> options,
    List<String> answer,
  ) => FieldFrame(
    error: _error,
    child: Semantics(
      container: true,
      explicitChildNodes: true,
      label: question.title,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          for (final option in options)
            _check(option, answer, answer.contains(option.value)),
        ],
      ),
    ),
  );

  Widget _check(
    SquishOption<String> option,
    List<String> answer,
    bool chosen,
  ) => PressDetector(
    key: ValueKey(option.value),
    onPressed: option.enabled
        ? () => _answer([
            for (final other in _question.options!)
              if (other.value == option.value
                  ? !chosen
                  : answer.contains(other.value))
                other.value,
          ])
        : null,
    latched: chosen,
    checked: chosen,
    builder: (context, state) => ChoiceCard(
      option,
      state: state,
      chosen: chosen,
      multiple: true,
      invalid: _error != null && (chosen || answer.isEmpty),
    ),
  );

  Widget _buttons(SquishQuestion question) {
    final words = SquishTheme.of(context).words;
    final last = _index == widget.questions.length - 1;
    return Row(
      spacing: 12,
      children: [
        if (_index > 0)
          SquishButton.icon(
            variant: SquishButtonVariant.outline,
            onPressed: () => _go(-1),
            icon: RotatedBox(
              quarterTurns: Directionality.of(context) == TextDirection.ltr
                  ? 1
                  : 3,
              child: const GlyphIcon(Glyph.arrow),
            ),
            semanticLabel: words.previous,
          ),
        if (!question.required)
          SquishButton(
            variant: SquishButtonVariant.ghost,
            onPressed: _skip,
            child: Text(words.skip),
          ),
        Expanded(
          child: SquishButton(
            onPressed: _next,
            child: Text(last ? widget.doneLabel ?? words.done : words.next),
          ),
        ),
      ],
    );
  }
}
