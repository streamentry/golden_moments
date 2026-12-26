part of 'moments_widgets.dart';

/// The small size at regular weight: helper lines, notes and notices.
TextStyle? _smallRegular(BuildContext context, Color color) {
  final text = Theme.of(context).textTheme;
  return text.bodySmall?.copyWith(
    color: color,
    fontWeight: FontWeight.w400,
    fontVariations: const [FontVariation.weight(400)],
    height: 1.3,
  );
}

// ── Notice ──────────

/// Why a [MomentsNotice] is on the page; it only changes the leading icon.
enum MomentsNoticeKind {
  /// Something to read. No icon, and not announced on its own.
  note,

  /// Something just finished well.
  done,

  /// Something did not work, or cannot be read.
  problem,
}

/// A blue block that tells the carer one thing, with any [actions] inside
/// it, the main one first. The words carry the meaning; the icon repeats it.
class MomentsNotice extends StatelessWidget {
  const new(
    this.text, {
    super.key,
    this.title,
    this.kind = MomentsNoticeKind.note,
    this.actions = const [],
  });

  /// A bold line above [text], for a notice without an icon.
  final String? title;
  final String text;
  final MomentsNoticeKind kind;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final style = _smallRegular(context, scheme.onTertiaryContainer);
    final icon = switch (kind) {
      MomentsNoticeKind.note => null,
      MomentsNoticeKind.done => GmMIcon.done,
      MomentsNoticeKind.problem => GmMIcon.alert,
    };
    // The icon's box is one line of text high, so it stays level with the
    // first line at every text size.
    final line =
        MediaQuery.textScalerOf(context)
            .clamp(maxScaleFactor: gmMCarerTextScaleMax)
            .scale(style?.fontSize ?? gmMCapSmall) *
        (style?.height ?? 1);
    final title = this.title;
    final sentence = MomentsCappedText(
      text,
      carer: true,
      style: style,
      cap: gmMCapSmall,
    );
    final words = title == null
        ? sentence
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              MomentsCappedText(
                title,
                carer: true,
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(color: scheme.onTertiaryContainer),
                cap: gmMCapLabel,
              ),
              const SizedBox(height: gmMStackTight),
              sentence,
            ],
          );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.tertiaryContainer,
        borderRadius: BorderRadius.circular(gmMRadiusThumb),
      ),
      child: Padding(
        padding: const EdgeInsets.all(gmMBoxInset),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              container: true,
              liveRegion: kind != MomentsNoticeKind.note,
              child: icon == null
                  ? words
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: gmMIconSize,
                          height: line,
                          child: OverflowBox(
                            minHeight: 0,
                            maxHeight: gmMIconSize,
                            child: MomentsIcon(
                              icon,
                              color: scheme.onTertiaryContainer,
                            ),
                          ),
                        ),
                        const SizedBox(width: gmMStackTight),
                        Expanded(child: words),
                      ],
                    ),
            ),
            for (final action in actions) ...[
              const SizedBox(height: gmMBoxInset),
              action,
            ],
          ],
        ),
      ),
    );
  }
}

/// How far something has come, for a [MomentsNotice]: it moves only when a
/// step is done. Read as a percentage.
class MomentsProgressBar extends StatelessWidget {
  const new({required this.value, super.key});

  /// From 0 to 1.
  final double value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      value: '${(value * 100).round()}%',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(gmMStackTight),
        child: SizedBox(
          height: gmMStackTight,
          child: ColoredBox(
            color: scheme.surface,
            child: FractionallySizedBox(
              alignment: AlignmentDirectional.centerStart,
              widthFactor: value.clamp(0, 1),
              child: ColoredBox(color: scheme.onTertiaryContainer),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Switch ──────────

/// The carer switch: green with a white knob when on, white with an outline
/// and a grey knob when off, and the same dimmed when it cannot be changed.
/// The position of the knob, not only the colour, tells the two apart.
class MomentsCarerSwitch extends StatelessWidget {
  const new({required this.value, required this.onChanged, super.key});

  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final line = value ? scheme.primary : scheme.outline;
    return Opacity(
      opacity: onChanged == null ? gmMDimmedOpacity : 1,
      child: Switch(
        value: value,
        onChanged: onChanged,
        padding: EdgeInsets.zero,
        // An empty icon keeps the knob the same size on and off.
        thumbIcon: const WidgetStatePropertyAll(Icon(null)),
        thumbColor: WidgetStatePropertyAll(
          value ? scheme.surface : scheme.outline,
        ),
        trackColor: WidgetStatePropertyAll(
          value ? scheme.primary : scheme.surface,
        ),
        trackOutlineColor: WidgetStatePropertyAll(line),
        trackOutlineWidth: const WidgetStatePropertyAll(gmMStrokeControl),
      ),
    );
  }
}

/// A setting that is on or off. The whole row is the target and is read as
/// one switch; with [onChanged] null it is locked, dimmed and says so.
class MomentsCarerSwitchRow extends StatelessWidget {
  const new({
    required this.title,
    required this.value,
    required this.onChanged,
    super.key,
    this.subtitle,
    this.image,
  });

  final String title;
  final String? subtitle;

  /// A picture of what is turned on or off, at the start of the row.
  final ImageProvider? image;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final change = onChanged;
    final subtitle = this.subtitle;
    return _Pressable(
      fill: scheme.surface,
      pressedFill: scheme.primaryContainer,
      onTap: change == null ? null : () => change(!value),
      radius: 0,
      minHeight: gmMCarerSwitchRowHeight,
      padding: const EdgeInsets.symmetric(
        horizontal: gmMBoxInset,
        vertical: gmMStack,
      ),
      ringInside: true,
      toggled: value,
      semanticsLabel: [title, ?subtitle].join(', '),
      excludeChildSemantics: true,
      child: Row(
        children: [
          if (image case final image?) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(gmMRadiusTileImage),
              child: Image(
                image: image,
                width: gmMTodayTilePicture,
                height: gmMTodayTilePicture,
                fit: BoxFit.cover,
                excludeFromSemantics: true,
                errorBuilder: (_, _, _) =>
                    const SizedBox.square(dimension: gmMTodayTilePicture),
              ),
            ),
            const SizedBox(width: gmMBoxInset),
          ],
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                MomentsCappedText(
                  title,
                  carer: true,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: scheme.onSurface,
                  ),
                  cap: gmMCapBody,
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: gmMLedge),
                  MomentsCappedText(
                    subtitle,
                    carer: true,
                    style: _smallRegular(context, scheme.onSurfaceVariant),
                    cap: gmMCapSmall,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: gmMBoxInset),
          ExcludeFocus(
            child: IgnorePointer(
              child: MomentsCarerSwitch(value: value, onChanged: change),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Fields ──────────

OutlineInputBorder _fieldBorder(Color color, double width, double radius) =>
    OutlineInputBorder(
      borderRadius: BorderRadius.circular(radius),
      borderSide: BorderSide(color: color, width: width),
    );

/// A labelled text field: bold label above, one help line below. The outline
/// turns green and thicker while it is being typed in.
class MomentsTextField extends StatelessWidget {
  const new({
    required this.label,
    required this.controller,
    super.key,
    this.help,
    this.focusNode,
    this.maxLines = 1,
    this.maxLength,
    this.onChanged,
    this.textInputAction,
    this.enabled = true,
  });

  final bool enabled;
  final String label;
  final TextEditingController controller;
  final String? help;
  final FocusNode? focusNode;

  /// How many lines it grows to before it scrolls.
  final int maxLines;

  /// Typing stops here; no counter is shown.
  final int? maxLength;
  final ValueChanged<String>? onChanged;
  final TextInputAction? textInputAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final help = this.help;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(
          child: MomentsCappedText(
            label,
            carer: true,
            style: theme.textTheme.labelSmall?.copyWith(
              color: scheme.onSurface,
            ),
            cap: gmMCapSmall,
          ),
        ),
        const SizedBox(height: gmMStackTight),
        Semantics(
          label: label,
          child: TextField(
            controller: controller,
            enabled: enabled,
            focusNode: focusNode,
            minLines: 1,
            maxLines: maxLines,
            maxLength: maxLength,
            onChanged: onChanged,
            textInputAction: textInputAction,
            textCapitalization: TextCapitalization.sentences,
            style: theme.textTheme.bodyLarge?.copyWith(color: scheme.onSurface),
            decoration: InputDecoration(
              counterText: '',
              filled: true,
              fillColor: scheme.surface,
              constraints: const BoxConstraints(minHeight: gmTargetPrimary),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: gmMBoxInset,
                vertical: gmMBoxInset,
              ),
              enabledBorder: _fieldBorder(
                scheme.outline,
                gmMStrokeHairline,
                gmMRadiusField,
              ),
              disabledBorder: _fieldBorder(
                scheme.outline,
                gmMStrokeHairline,
                gmMRadiusField,
              ),
              focusedBorder: _fieldBorder(
                scheme.primary,
                gmMStrokeControl,
                gmMRadiusField,
              ),
            ),
          ),
        ),
        if (help != null) ...[
          const SizedBox(height: gmMStackTight),
          MomentsCappedText(
            help,
            carer: true,
            style: _smallRegular(context, scheme.onSurfaceVariant),
            cap: gmMCapSmall,
          ),
        ],
      ],
    );
  }
}

/// A search pill: the magnifier, what to look for, and a clear button once
/// something is typed.
class MomentsSearchField extends StatelessWidget {
  const new({
    required this.hint,
    required this.clearLabel,
    required this.controller,
    super.key,
    this.onChanged,
  });

  final String hint;

  /// The spoken name of the clear button.
  final String clearLabel;
  final TextEditingController controller;

  /// Also called, with an empty text, by the clear button.
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return ValueListenableBuilder(
      valueListenable: controller,
      builder: (context, value, _) => TextField(
        controller: controller,
        onChanged: onChanged,
        autocorrect: false,
        textInputAction: TextInputAction.search,
        style: theme.textTheme.bodyLarge?.copyWith(color: scheme.onSurface),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: theme.textTheme.bodyLarge?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
          filled: true,
          fillColor: scheme.surface,
          constraints: const BoxConstraints(minHeight: gmTargetPrimary),
          contentPadding: const EdgeInsets.symmetric(vertical: gmMBoxInset),
          prefixIcon: Padding(
            padding: const EdgeInsetsDirectional.only(
              start: gmMBoxInset,
              end: gmMStackTight,
            ),
            child: MomentsIcon(GmMIcon.search, color: scheme.primary),
          ),
          prefixIconConstraints: const BoxConstraints(),
          suffixIcon: value.text.isEmpty
              ? null
              : Padding(
                  padding: const EdgeInsetsDirectional.only(end: gmMLedge),
                  child: IconButton(
                    constraints: const BoxConstraints.tightFor(
                      width: gmTargetPrimary,
                      height: gmTargetPrimary,
                    ),
                    tooltip: clearLabel,
                    onPressed: () {
                      controller.clear();
                      onChanged?.call('');
                    },
                    icon: MomentsIcon(GmMIcon.close, color: scheme.primary),
                  ),
                ),
          suffixIconConstraints: const BoxConstraints(),
          enabledBorder: _fieldBorder(
            scheme.outline,
            gmMStrokeHairline,
            gmMRadiusSheet,
          ),
          focusedBorder: _fieldBorder(
            scheme.primary,
            gmMStrokeControl,
            gmMRadiusSheet,
          ),
        ),
      ),
    );
  }
}

// ── Picture card ──────────

/// A picture in the carer's library: square, with its name on a row below.
/// Nothing is drawn over the picture itself.
///
/// The heart at the end of the row is its own button ([onFavorite]); without
/// it there is no heart. A hidden picture is veiled and its row says
/// [hiddenLabel] with an icon instead.
class MomentsPictureCard extends StatelessWidget {
  const new({
    required this.name,
    required this.image,
    required this.onTap,
    super.key,
    this.favorite = false,
    this.favoriteLabel,
    this.onFavorite,
    this.hiddenLabel,
    this.stateLabel,
  });

  final String name;

  /// Null leaves a plain frame.
  final ImageProvider? image;
  final VoidCallback? onTap;
  final bool favorite;

  /// The spoken name of the heart button, such as "Favorite, Rose garden".
  final String? favoriteLabel;
  final VoidCallback? onFavorite;

  /// Set when the picture is hidden: the word shown on the row.
  final String? hiddenLabel;

  /// Read after the name when it is not [hiddenLabel].
  final String? stateLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final image = this.image;
    final hidden = hiddenLabel;
    final nameStyle = theme.textTheme.labelSmall?.copyWith(
      color: hidden == null ? scheme.onSurface : scheme.onSurfaceVariant,
    );
    final picture = ExcludeSemantics(
      child: AspectRatio(
        aspectRatio: 1,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(gmMRadiusTileImage),
          child: Stack(
            fit: StackFit.expand,
            children: [
              ColoredBox(color: scheme.surfaceContainerLowest),
              if (image != null) _CardImage(image),
              if (hidden != null)
                ColoredBox(
                  color: scheme.surface.withValues(alpha: gmMHiddenVeilOpacity),
                ),
            ],
          ),
        ),
      ),
    );
    final words = ExcludeSemantics(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MomentsCappedText(
            name,
            carer: true,
            style: nameStyle,
            cap: gmMCapSmall,
          ),
          if (hidden != null)
            Row(
              children: [
                MomentsIcon(
                  GmMIcon.eyeOff,
                  size: gmMSection,
                  color: scheme.onSurfaceVariant,
                ),
                const SizedBox(width: gmMLedge),
                Expanded(
                  child: MomentsCappedText(
                    hidden,
                    carer: true,
                    style: nameStyle,
                    cap: gmMCapSmall,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
    return _Pressable(
      fill: scheme.surface,
      pressedFill: scheme.primaryContainer,
      edge: scheme.outlineVariant,
      outline: scheme.outlineVariant,
      outlineWidth: gmMStrokeHairline,
      radius: gmMRadiusTile,
      onTap: onTap,
      // The heart's 56 touch area reaches the card's end edge; the picture
      // and the words keep their own inset there.
      padding: const EdgeInsetsDirectional.fromSTEB(
        gmMTileInset,
        gmMTileInset,
        0,
        gmMTileInset,
      ),
      semanticsLabel: [name, ?hidden, ?stateLabel].join(', '),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: gmMTileInset),
            child: picture,
          ),
          const SizedBox(height: gmMLedge),
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: gmTargetPrimary),
            child: Row(
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: gmMLedge),
                    child: words,
                  ),
                ),
                if (onFavorite != null && hidden == null)
                  _Heart(
                    filled: favorite,
                    label: favoriteLabel ?? '',
                    onTap: onFavorite!,
                  )
                else
                  const SizedBox(width: gmMTileInset),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// [image] cropped to fill its box and decoded at a card's size, not its own:
/// a page of the library has many paintings at once.
class _CardImage extends StatelessWidget {
  const new(this.image);

  final ImageProvider image;

  @override
  Widget build(BuildContext context) => Image(
    image: ResizeImage.resizeIfNeeded(
      (gmMCardDecodeWidth * MediaQuery.devicePixelRatioOf(context)).ceil(),
      null,
      image,
    ),
    fit: BoxFit.cover,
    errorBuilder: (_, _, _) => const SizedBox.expand(),
  );
}

/// A theme in the carer's library: one of its pictures, its name and how
/// many pictures it has, centred.
class MomentsThemeTile extends StatelessWidget {
  const new({
    required this.name,
    required this.detail,
    required this.image,
    required this.onTap,
    super.key,
  });

  final String name;
  final String detail;
  final ImageProvider image;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return _Pressable(
      fill: scheme.surface,
      pressedFill: scheme.primaryContainer,
      edge: scheme.outlineVariant,
      outline: scheme.outlineVariant,
      outlineWidth: gmMStrokeHairline,
      radius: gmMRadiusTile,
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(
        gmMTileInset,
        gmMTileInset,
        gmMTileInset,
        gmMStack,
      ),
      semanticsLabel: '$name, $detail',
      excludeChildSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 1,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(gmMRadiusTileImage),
              child: ColoredBox(
                color: scheme.surfaceContainerLowest,
                child: _CardImage(image),
              ),
            ),
          ),
          const SizedBox(height: gmMStackTight),
          MomentsCappedText(
            name,
            carer: true,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelSmall
                ?.copyWith(color: scheme.onSurface),
            cap: gmMCapSmall,
          ),
          MomentsCappedText(
            detail,
            carer: true,
            textAlign: TextAlign.center,
            style: _smallRegular(context, scheme.onSurfaceVariant),
            cap: gmMCapSmall,
          ),
        ],
      ),
    );
  }
}

/// A picture kept out of the activities: a small picture, its name and
/// theme, and one button that brings it back. At large text they stand one
/// above the other.
class MomentsHiddenPictureRow extends StatelessWidget {
  const new({
    required this.name,
    required this.detail,
    required this.image,
    required this.actionLabel,
    required this.actionSemantics,
    required this.onAction,
    super.key,
  });

  final String name;
  final String detail;
  final ImageProvider image;
  final String actionLabel;

  /// The spoken name of the button, which also names the picture.
  final String actionSemantics;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final large =
        MediaQuery.textScalerOf(context).scale(gmMCapSmall) / gmMCapSmall >=
        gmMCarerStackedScale;
    final thumb = ExcludeSemantics(
      child: SizedBox.square(
        dimension: gmMThumbSize,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(gmMRadiusThumb),
          child: ColoredBox(
            color: scheme.surfaceContainerLowest,
            child: _CardImage(image),
          ),
        ),
      ),
    );
    final words = MergeSemantics(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MomentsCappedText(
            name,
            carer: true,
            style: theme.textTheme.bodyLarge?.copyWith(color: scheme.onSurface),
            cap: gmMCapBody,
          ),
          const SizedBox(height: gmMLedge),
          MomentsCappedText(
            detail,
            carer: true,
            style: _smallRegular(context, scheme.onSurfaceVariant),
            cap: gmMCapSmall,
          ),
        ],
      ),
    );
    final button = _Pressable(
      fill: scheme.surface,
      pressedFill: scheme.primaryContainer,
      onTap: onAction,
      radius: gmMRadiusField,
      padding: EdgeInsets.symmetric(horizontal: large ? 0 : gmMLedge),
      semanticsLabel: actionSemantics,
      excludeChildSemantics: true,
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        widthFactor: 1,
        heightFactor: 1,
        child: MomentsCappedText(
          actionLabel,
          carer: true,
          style: theme.textTheme.labelSmall?.copyWith(color: scheme.primary),
          cap: gmMCapSmall,
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.all(gmMStack),
      child: large
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                thumb,
                const SizedBox(height: gmMStack),
                words,
                button,
              ],
            )
          : Row(
              spacing: gmMStack,
              children: [
                thumb,
                Expanded(child: words),
                button,
              ],
            ),
    );
  }
}

class _Heart extends StatelessWidget {
  const new({required this.filled, required this.label, required this.onTap});

  final bool filled;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return _Pressable(
      fill: scheme.surface.withValues(alpha: 0),
      pressedFill: scheme.primaryContainer,
      onTap: onTap,
      // Drawn 44, touched on 56.
      minHeight: gmMHeartSize,
      minWidth: gmMHeartSize,
      faceInset: const EdgeInsets.all((gmTargetPrimary - gmMHeartSize) / 2),
      toggled: filled,
      semanticsLabel: label,
      excludeChildSemantics: true,
      child: Center(
        widthFactor: 1,
        child: MomentsIcon(
          filled ? GmMIcon.heartFilled : GmMIcon.heart,
          color: scheme.primary,
        ),
      ),
    );
  }
}

// ── Question ──────────

/// The card of a question that removes something: what is lost in plain
/// words, the safe answer first, the removing one below it.
///
/// The buttons always stay in view. When the words do not fit above them
/// they scroll, fading at the bottom until the end is reached. On a screen
/// too low for that (a phone on its side) the whole card scrolls.
class MomentsQuestionCard extends StatefulWidget {
  const new({
    required this.title,
    required this.body,
    required this.cancelLabel,
    required this.actionLabel,
    required this.onCancel,
    required this.onAction,
    super.key,
    this.removes = true,
  });

  /// False for a question that takes nothing away: the action is then the
  /// main button, on top, and the way out is below it.
  final bool removes;
  final String title;
  final String body;
  final String cancelLabel;
  final String actionLabel;
  final VoidCallback onCancel;
  final VoidCallback onAction;

  @override
  State<MomentsQuestionCard> createState() => _MomentsQuestionCardState();
}

class _MomentsQuestionCardState extends State<MomentsQuestionCard> {
  bool _more = false;

  bool _measure(ScrollMetrics metrics) {
    final more = metrics.extentAfter > 1;
    if (more != _more) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _more = more);
      });
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final words = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: MomentsCappedText(
            widget.title,
            carer: true,
            style: theme.textTheme.titleLarge?.copyWith(
              color: scheme.onSurface,
            ),
            cap: gmMCapTitle,
          ),
        ),
        const SizedBox(height: gmMStackTight),
        MomentsCappedText(
          widget.body,
          carer: true,
          style: theme.textTheme.bodyLarge?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
          cap: gmMCapBody,
        ),
      ],
    );
    final buttons = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!widget.removes) ...[
          MomentsCarerButton(label: widget.actionLabel, onTap: widget.onAction),
          const SizedBox(height: gmMBoxInset),
        ],
        MomentsCarerButton(
          label: widget.cancelLabel,
          outlined: !widget.removes,
          onTap: widget.onCancel,
        ),
        if (widget.removes) ...[
          const SizedBox(height: gmMBoxInset),
          MomentsCarerButton(
            label: widget.actionLabel,
            danger: true,
            onTap: widget.onAction,
          ),
        ],
      ],
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(gmMRadiusTile),
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          if (box.maxHeight < gmMDialogPinnedMinHeight) {
            return SingleChildScrollView(
              padding: const EdgeInsets.all(gmMSheetInset),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  words,
                  const SizedBox(height: gmMSheetInset),
                  buttons,
                ],
              ),
            );
          }
          return Padding(
            padding: const EdgeInsets.all(gmMSheetInset),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Flexible(
                  child: NotificationListener<ScrollMetricsNotification>(
                    onNotification: (n) => _measure(n.metrics),
                    child: NotificationListener<ScrollNotification>(
                      onNotification: (n) => _measure(n.metrics),
                      child: ShaderMask(
                        blendMode: BlendMode.dstIn,
                        shaderCallback: (bounds) => LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: [
                            0,
                            math.max(0, 1 - gmMDialogFade / bounds.height),
                            1,
                          ],
                          colors: [
                            scheme.surface,
                            scheme.surface,
                            scheme.surface.withValues(alpha: _more ? 0 : 1),
                          ],
                        ).createShader(bounds),
                        child: SingleChildScrollView(child: words),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: gmMSheetInset),
                buttons,
              ],
            ),
          );
        },
      ),
    );
  }
}

/// The one gold tile of a chooser: Today's pictures in Look together, Play
/// again in Picture pairs. A picture, the name and one line.
class MomentsTodayTile extends StatelessWidget {
  const new({
    required this.name,
    required this.detail,
    required this.image,
    required this.onTap,
    super.key,
    this.largeName = false,
  });

  /// The name in the size of a title (Play again).
  final bool largeName;

  static (TextStyle?, double) _nameStyle(
    BuildContext context, {
    required bool largeName,
  }) {
    final text = Theme.of(context).textTheme;
    return largeName
        ? (text.titleLarge, gmMCapTitle)
        : (text.labelLarge?.copyWith(height: 1.25), gmMCapButton);
  }

  static double _wordRoom(double width) =>
      width -
      (gmMTileInset + gmMTodayTilePicture + 3 * gmMBoxInset + gmMIconSize);

  /// Whether [name] is one line in the large size on a tile [width] wide.
  static bool fitsLargeName(
    BuildContext context, {
    required double width,
    required String name,
  }) {
    final (style, cap) = _nameStyle(context, largeName: true);
    return momentsLineWidth(context, name, style, cap) <= _wordRoom(width);
  }

  /// How tall a tile [width] wide is with these words.
  static double heightOf(
    BuildContext context, {
    required double width,
    required String name,
    required String detail,
    bool largeName = false,
  }) {
    final (style, cap) = _nameStyle(context, largeName: largeName);
    final room = _wordRoom(width);
    return 2 * gmMTileInset +
        gmMLedge +
        math.max(
          gmMTodayTilePicture,
          momentsTextHeight(context, name, style, cap, room) +
              gmMLedge +
              momentsTextHeight(
                context,
                detail,
                Theme.of(context).textTheme.bodyLarge,
                gmMCapButton,
                room,
              ),
        );
  }

  final String name;
  final String detail;
  final ImageProvider image;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final (nameStyle, nameCap) = _nameStyle(context, largeName: largeName);
    return _Pressable(
      fill: scheme.primary,
      pressedFill: scheme.primaryContainer,
      edge: gmMPlayerActionEdge,
      onTap: onTap,
      radius: gmMRadiusTile,
      padding: const EdgeInsetsDirectional.fromSTEB(
        gmMTileInset,
        gmMTileInset,
        gmMBoxInset,
        gmMTileInset,
      ),
      semanticsLabel: '$name, $detail',
      excludeChildSemantics: true,
      child: Row(
        spacing: gmMBoxInset,
        children: [
          SizedBox.square(
            dimension: gmMTodayTilePicture,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(gmMRadiusTileImage),
              child: _CardImage(image),
            ),
          ),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: gmMLedge,
              children: [
                MomentsCappedText(
                  name,
                  style: nameStyle?.copyWith(color: scheme.onPrimary),
                  cap: nameCap,
                ),
                MomentsCappedText(
                  detail,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: scheme.onPrimary,
                  ),
                  cap: gmMCapButton,
                ),
              ],
            ),
          ),
          MomentsIcon(GmMIcon.arrowRight, color: scheme.onPrimary),
        ],
      ),
    );
  }
}

/// The family photos above the scenes to choose from: the first photo, the
/// name and how many there are, from edge to edge.
class MomentsPhotosTile extends StatelessWidget {
  const new({
    required this.name,
    required this.detail,
    required this.image,
    required this.onTap,
    super.key,
  });

  final String name;
  final String detail;
  final ImageProvider image;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return _Pressable(
      fill: scheme.surfaceContainerHighest,
      pressedFill: scheme.surfaceContainerHigh,
      edge: gmMPlayerTileEdge,
      onTap: onTap,
      radius: gmMRadiusTile,
      padding: const EdgeInsetsDirectional.fromSTEB(
        gmMTileInset,
        gmMTileInset,
        gmMBoxInset,
        gmMTileInset,
      ),
      semanticsLabel: '$name, $detail',
      excludeChildSemantics: true,
      child: Row(
        spacing: gmMBoxInset,
        children: [
          SizedBox.square(
            dimension: gmMPhotosTilePicture,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(gmMRadiusTileImage),
              child: ColoredBox(
                color: scheme.surfaceContainerHigh,
                child: _CardImage(image),
              ),
            ),
          ),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: gmMLedge,
              children: [
                MomentsCappedText(
                  name,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: scheme.onSurface,
                  ),
                  cap: gmMCapLabel,
                ),
                MomentsCappedText(
                  detail,
                  style: _smallRegular(context, scheme.onSurfaceVariant),
                  cap: gmMCapSmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// One of a few things to try, in a [MomentsCarerCard]: its number and the
/// words. Nothing to tap.
class MomentsNumberedRow extends StatelessWidget {
  const new({required this.number, required this.text, super.key});

  final int number;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.all(gmMBoxInset),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: gmMStack,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: gmMBoxInset),
              child: MomentsCappedText(
                '$number',
                carer: true,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: theme.colorScheme.primary,
                  height: theme.textTheme.bodyLarge?.height,
                ),
                cap: gmMCapBody,
              ),
            ),
            Expanded(
              child: MomentsCappedText(
                text,
                carer: true,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onSurface,
                ),
                cap: gmMCapBody,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A bold line and a paragraph in a [MomentsCarerCard]. Nothing to tap, no
/// mark that could read as a checklist.
class MomentsReadingRow extends StatelessWidget {
  const new({required this.title, required this.text, super.key});

  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.onSurface;
    return Padding(
      padding: const EdgeInsets.all(gmMBoxInset),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: gmMLedge,
        children: [
          Semantics(
            header: true,
            child: MomentsCappedText(
              title,
              carer: true,
              style: theme.textTheme.titleMedium?.copyWith(color: color),
              cap: gmMCapLabel,
            ),
          ),
          MomentsCappedText(
            text,
            carer: true,
            style: theme.textTheme.bodyLarge?.copyWith(color: color),
            cap: gmMCapBody,
          ),
        ],
      ),
    );
  }
}

/// A suggestion with a dot before it: something to read, not to tap.
class MomentsBulletText extends StatelessWidget {
  const new(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.bodyLarge?.copyWith(
      color: theme.colorScheme.onSurface,
    );
    // The dot stands in the middle of the first line at every text size.
    final line =
        MediaQuery.textScalerOf(context).scale(style?.fontSize ?? gmMCapBody) *
        (style?.height ?? 1);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: gmMStack,
      children: [
        SizedBox(
          height: line,
          child: Center(
            child: SizedBox.square(
              dimension: gmMStackTight,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
        ),
        Expanded(
          child: MomentsCappedText(
            text,
            carer: true,
            style: style,
            cap: gmMCapBody,
          ),
        ),
      ],
    );
  }
}

/// A saved note in a [MomentsCarerCard]: what it is about, what was written
/// and a red "Remove" beside it, under it at large text.
class MomentsNoteRow extends StatelessWidget {
  const new({
    required this.title,
    required this.detail,
    required this.removeLabel,
    required this.removeSpoken,
    required this.onRemove,
    super.key,
  });

  final String title;
  final String detail;
  final String removeLabel;

  /// Says which note the button removes.
  final String removeSpoken;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final large =
        MediaQuery.textScalerOf(context).scale(gmMCapSmall) / gmMCapSmall >=
        gmMCarerStackedScale;
    final words = MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: gmMLedge,
        children: [
          MomentsCappedText(
            title,
            carer: true,
            style: theme.textTheme.bodyLarge?.copyWith(color: scheme.onSurface),
            cap: gmMCapBody,
          ),
          MomentsCappedText(
            detail,
            carer: true,
            style: _smallRegular(context, scheme.onSurfaceVariant),
            cap: gmMCapSmall,
          ),
        ],
      ),
    );
    final remove = Semantics(
      button: true,
      label: removeSpoken,
      excludeSemantics: true,
      onTap: onRemove,
      child: TextButton(
        style: TextButton.styleFrom(
          foregroundColor: scheme.error,
          minimumSize: const Size.square(gmTargetPrimary),
          padding: EdgeInsets.symmetric(horizontal: large ? 0 : gmMStackTight),
        ),
        onPressed: onRemove,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: gmMStackTight,
          children: [
            MomentsIcon(GmMIcon.trash, color: scheme.error),
            Flexible(
              child: MomentsCappedText(
                removeLabel,
                carer: true,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: scheme.error,
                ),
                cap: gmMCapLabel,
              ),
            ),
          ],
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.all(gmMBoxInset),
      child: large
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [words, remove],
            )
          : Row(
              spacing: gmMStack,
              children: [
                Expanded(child: words),
                remove,
              ],
            ),
    );
  }
}
