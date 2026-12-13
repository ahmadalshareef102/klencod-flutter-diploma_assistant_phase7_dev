import 'package:flutter/material.dart';

/// عرض مريح للشاشات العريضة: يتوسّط المحتوى بعرض أقصى ويملأ الباقي بلون الخلفية.
class DesktopFrame extends StatelessWidget {
  final Widget child;
  final double maxWidth;
  const DesktopFrame({super.key, required this.child, this.maxWidth = 1000});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      if (box.maxWidth < maxWidth + 120) return child;
      return ColoredBox(
        color: Theme.of(context).scaffoldBackgroundColor,
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: child,
          ),
        ),
      );
    });
  }
}

/// مسار صفحة يطبّق [DesktopFrame] تلقائياً.
class AppRoute<T> extends MaterialPageRoute<T> {
  AppRoute({required WidgetBuilder builder, super.settings})
      : super(builder: (ctx) => DesktopFrame(child: builder(ctx)));
}

/// قائمة تتحول إلى عمودين على الشاشة العريضة.
class AdaptiveListView extends StatelessWidget {
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final EdgeInsetsGeometry padding;
  final double spacing;
  final double twoColumnsFrom;

  const AdaptiveListView({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.padding = const EdgeInsets.all(16),
    this.spacing = 10,
    this.twoColumnsFrom = 760,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      if (box.maxWidth < twoColumnsFrom) {
        return ListView.separated(
          padding: padding,
          itemCount: itemCount,
          separatorBuilder: (_, __) => SizedBox(height: spacing),
          itemBuilder: itemBuilder,
        );
      }
      final resolved = padding.resolve(Directionality.of(context));
      final inner = box.maxWidth - resolved.left - resolved.right;
      final w = (inner - 12) / 2;
      return SingleChildScrollView(
        padding: padding,
        child: Wrap(
          spacing: 12,
          runSpacing: spacing,
          children: <Widget>[
            for (var i = 0; i < itemCount; i++)
              SizedBox(width: w, child: itemBuilder(context, i)),
          ],
        ),
      );
    });
  }
}
