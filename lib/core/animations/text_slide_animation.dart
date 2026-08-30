import 'package:flutter/material.dart';

/// ─────────────────────────────────────────────────────────────
/// Text Slide Animations for the Ventures App
///
/// Provides letter-by-letter, word-by-word, and typewriter text
/// entrance animations. All respect reduceMotion.
/// ─────────────────────────────────────────────────────────────

/// Letter-by-letter slide-in animation from left
/// Usage: SlideInText(text: 'Hello World', style: TextStyle(...))
class SlideInText extends StatefulWidget {
  final String text;
  final TextStyle? style;
  final Duration? delay;
  final Duration? durationPerChar;
  final TextAlign? textAlign;
  final int? maxLines;

  const SlideInText({
    super.key,
    required this.text,
    this.style,
    this.delay,
    this.durationPerChar,
    this.textAlign,
    this.maxLines,
  });

  @override
  State<SlideInText> createState() => _SlideInTextState();
}

class _SlideInTextState extends State<SlideInText>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _opacityAnimation;
  late List<Animation<double>> _charOffsets;
  bool _isAnimating = false;

  @override
  void initState() {
    super.initState();
    final msPerChar = widget.durationPerChar?.inMilliseconds ?? 30;
    _controller = AnimationController(
      vsync: this,
      duration: Duration(
        milliseconds: widget.text.length * msPerChar,
      ),
    );

    _opacityAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );

    // Create staggered animations for each character
    final totalMs = _controller.duration!.inMilliseconds;
    _charOffsets = List.generate(widget.text.length, (index) {
      final start = (index * msPerChar) / totalMs;
      final end = (start + 0.3).clamp(0.0, 1.0);
      return Tween<double>(begin: -20.0, end: 0.0).animate(
        CurvedAnimation(
          parent: _controller,
          curve: Interval(start, end, curve: Curves.easeOutCubic),
        ),
      );
    });

    // Start animation after delay
    Future.delayed(widget.delay ?? Duration.zero, () {
      if (mounted) {
        setState(() => _isAnimating = true);
        _controller.forward();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Respect reduceMotion — skip animation entirely
    if (MediaQuery.of(context).disableAnimations) {
      return Text(widget.text, style: widget.style, textAlign: widget.textAlign, maxLines: widget.maxLines);
    }

    if (!_isAnimating) {
      return Text(widget.text, style: widget.style, textAlign: widget.textAlign, maxLines: widget.maxLines);
    }

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Text.rich(
          TextSpan(
            children: List.generate(widget.text.length, (index) {
              return WidgetSpan(
                child: Transform.translate(
                  offset: Offset(_charOffsets[index].value, 0),
                  child: Opacity(
                    opacity: _opacityAnimation.value,
                    child: Text(
                      widget.text[index],
                      style: widget.style,
                    ),
                  ),
                ),
              );
            }),
          ),
          textAlign: widget.textAlign,
          maxLines: widget.maxLines,
        );
      },
    );
  }
}

/// Word-by-word slide-in animation
/// Usage: SlideInWords(text: 'Hello Beautiful World', style: TextStyle(...))
class SlideInWords extends StatefulWidget {
  final String text;
  final TextStyle? style;
  final Duration? delay;
  final Duration? durationPerWord;
  final TextAlign? textAlign;
  final int? maxLines;

  const SlideInWords({
    super.key,
    required this.text,
    this.style,
    this.delay,
    this.durationPerWord,
    this.textAlign,
    this.maxLines,
  });

  @override
  State<SlideInWords> createState() => _SlideInWordsState();
}

class _SlideInWordsState extends State<SlideInWords>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late List<Animation<double>> _wordOffsets;
  late List<Animation<double>> _wordOpacities;
  bool _isAnimating = false;

  @override
  void initState() {
    super.initState();
    final words = widget.text.split(' ');
    final msPerWord = widget.durationPerWord?.inMilliseconds ?? 100;
    _controller = AnimationController(
      vsync: this,
      duration: Duration(
        milliseconds: words.length * msPerWord,
      ),
    );

    final totalMs = _controller.duration!.inMilliseconds;
    _wordOffsets = List.generate(words.length, (index) {
      final start = (index * msPerWord) / totalMs;
      final end = (start + 0.4).clamp(0.0, 1.0);
      return Tween<double>(begin: -30.0, end: 0.0).animate(
        CurvedAnimation(
          parent: _controller,
          curve: Interval(start, end, curve: Curves.easeOutCubic),
        ),
      );
    });

    _wordOpacities = List.generate(words.length, (index) {
      final start = (index * msPerWord) / totalMs;
      final end = (start + 0.3).clamp(0.0, 1.0);
      return Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(
          parent: _controller,
          curve: Interval(start, end, curve: Curves.easeOut),
        ),
      );
    });

    Future.delayed(widget.delay ?? Duration.zero, () {
      if (mounted) {
        setState(() => _isAnimating = true);
        _controller.forward();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Respect reduceMotion
    if (MediaQuery.of(context).disableAnimations) {
      return Text(widget.text, style: widget.style, textAlign: widget.textAlign, maxLines: widget.maxLines);
    }

    if (!_isAnimating) {
      return Text(widget.text, style: widget.style, textAlign: widget.textAlign, maxLines: widget.maxLines);
    }

    final words = widget.text.split(' ');
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Text.rich(
          TextSpan(
            children: List.generate(words.length, (index) {
              return WidgetSpan(
                child: Transform.translate(
                  offset: Offset(_wordOffsets[index].value, 0),
                  child: Opacity(
                    opacity: _wordOpacities[index].value,
                    child: Text(
                      '${words[index]} ',
                      style: widget.style,
                    ),
                  ),
                ),
              );
            }),
          ),
          textAlign: widget.textAlign,
          maxLines: widget.maxLines,
        );
      },
    );
  }
}

/// Typewriter effect — text appears character by character
/// Usage: TypewriterText(text: 'Hello World', style: TextStyle(...))
class TypewriterText extends StatefulWidget {
  final String text;
  final TextStyle? style;
  final Duration? delay;
  final Duration? speed;
  final TextAlign? textAlign;

  const TypewriterText({
    super.key,
    required this.text,
    this.style,
    this.delay,
    this.speed,
    this.textAlign,
  });

  @override
  State<TypewriterText> createState() => _TypewriterTextState();
}

class _TypewriterTextState extends State<TypewriterText>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<int> _characterCount;

  @override
  void initState() {
    super.initState();
    final msPerChar = widget.speed?.inMilliseconds ?? 50;
    _controller = AnimationController(
      vsync: this,
      duration: Duration(
        milliseconds: widget.text.length * msPerChar,
      ),
    );
    _characterCount = IntTween(begin: 0, end: widget.text.length).animate(
      CurvedAnimation(parent: _controller, curve: Curves.linear),
    );

    Future.delayed(widget.delay ?? Duration.zero, () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Respect reduceMotion — just show the full text
    if (MediaQuery.of(context).disableAnimations) {
      return Text(
        widget.text,
        style: widget.style,
        textAlign: widget.textAlign,
      );
    }

    return AnimatedBuilder(
      animation: _characterCount,
      builder: (context, child) {
        return Text(
          widget.text.substring(0, _characterCount.value),
          style: widget.style,
          textAlign: widget.textAlign,
        );
      },
    );
  }
}
