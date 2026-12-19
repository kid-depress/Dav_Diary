import 'package:flutter/material.dart';

/// A tinted panel that can composite over scrolling content without sampling it.
class GlassPanel extends StatelessWidget {
  const GlassPanel({super.key, required this.child, this.radius = 34});
  final Widget child;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final dark = c.brightness == Brightness.dark;
    final solid = MediaQuery.highContrastOf(context);
    final shape = RoundedSuperellipseBorder(
      borderRadius: BorderRadius.circular(radius),
    );
    return DecoratedBox(
      decoration: ShapeDecoration(
        shape: shape,
        shadows: [
          BoxShadow(
            color: c.shadow.withValues(alpha: dark ? .23 : .075),
            offset: const Offset(0, 7),
            blurRadius: 26,
          ),
        ],
      ),
      child: ClipPath(
        clipper: ShapeBorderClipper(shape: shape),
        child: DecoratedBox(
          decoration: ShapeDecoration(
            shape: shape.copyWith(
              side: BorderSide(
                color: Colors.white.withValues(alpha: dark ? .15 : .85),
                width: 1.1,
              ),
            ),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                c.surfaceContainerLowest.withValues(alpha: solid ? 1 : .99),
                c.surfaceContainerLow.withValues(alpha: solid ? 1 : .94),
                c.surfaceContainerLowest.withValues(alpha: solid ? 1 : .97),
              ],
            ),
          ),
          child: Material(type: MaterialType.transparency, child: child),
        ),
      ),
    );
  }
}

class ContentWidth extends StatelessWidget {
  const ContentWidth({super.key, required this.child, this.width = 760});
  final Widget child;
  final double width;
  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: width),
      child: child,
    ),
  );
}

class EmptyMessage extends StatelessWidget {
  const EmptyMessage({
    super.key,
    required this.icon,
    required this.title,
    this.detail,
    this.action,
  });
  final IconData icon;
  final String title;
  final String? detail;
  final Widget? action;
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final c = t.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 104,
            height: 84,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Transform.rotate(
                  angle: -.14,
                  child: Container(
                    width: 70,
                    height: 70,
                    decoration: ShapeDecoration(
                      color: c.primary.withValues(alpha: .11),
                      shape: RoundedSuperellipseBorder(
                        borderRadius: BorderRadius.circular(25),
                      ),
                    ),
                  ),
                ),
                Transform.rotate(
                  angle: .1,
                  child: Icon(icon, size: 36, color: c.primary),
                ),
                Positioned(
                  right: 3,
                  top: 1,
                  child: Icon(
                    Icons.auto_awesome_rounded,
                    color: c.tertiary,
                    size: 20,
                  ),
                ),
                Positioned(
                  left: 4,
                  bottom: 9,
                  child: Icon(
                    Icons.auto_awesome_rounded,
                    color: c.primary,
                    size: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: t.textTheme.titleLarge,
          ),
          if (detail != null) ...[
            const SizedBox(height: 7),
            Text(
              detail!,
              textAlign: TextAlign.center,
              style: t.textTheme.bodyMedium!.copyWith(
                color: c.onSurfaceVariant,
              ),
            ),
          ],
          if (action != null) ...[const SizedBox(height: 20), action!],
        ],
      ),
    );
  }
}
