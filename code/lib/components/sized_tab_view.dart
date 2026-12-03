import 'dart:ui' show lerpDouble;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

/// Swipeable pages for a [TabBar], like [TabBarView], but only as tall as
/// the page showing, so it fits in a sheet sized to its content.
///
/// While swiping, the height blends between the two pages in view, so it
/// follows the finger. Each page is laid out at its natural height and
/// measured; until a page has been measured, the last known height is
/// used.
class SizedTabView extends StatefulWidget {
  const SizedTabView({
    super.key,
    required this.controller,
    required this.children,
  });

  /// Shared with the [TabBar], to stay in step with it both ways.
  final TabController controller;
  final List<Widget> children;

  @override
  State<SizedTabView> createState() => _SizedTabViewState();
}

class _SizedTabViewState extends State<SizedTabView> {
  late final _pages = PageController(initialPage: widget.controller.index)
    ..addListener(_onScroll);

  /// Each page's natural height, once measured.
  final _heights = <int, double>{};

  /// True while the pages animate to a tab that was tapped, so the scroll
  /// isn't fed back into the controller.
  bool _followingTabs = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onTabChanged);
  }

  @override
  void didUpdateWidget(SizedTabView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onTabChanged);
      widget.controller.addListener(_onTabChanged);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onTabChanged);
    _pages.dispose();
    super.dispose();
  }

  /// A tab was tapped: slide to its page.
  void _onTabChanged() {
    final controller = widget.controller;
    if (!controller.indexIsChanging || !_pages.hasClients) return;
    _followingTabs = true;
    _pages
        .animateToPage(
          controller.index,
          duration: kTabScrollDuration,
          curve: Curves.ease,
        )
        .whenComplete(() => _followingTabs = false);
  }

  /// The pages moved: update the height, and (for a swipe) the tab bar's
  /// indicator, which follows [TabController.offset].
  void _onScroll() {
    setState(() {}); // the height follows the scroll position

    final controller = widget.controller;
    if (_followingTabs || controller.indexIsChanging) return;
    final page = _page;
    final index = page.round();
    if (index != controller.index) controller.index = index;
    controller.offset = (page - index).clamp(-1.0, 1.0);
  }

  double get _page {
    if (_pages.hasClients && _pages.position.haveDimensions) {
      return _pages.page ?? widget.controller.index.toDouble();
    }
    return widget.controller.index.toDouble();
  }

  void _measured(int index, double height) {
    if (_heights[index] == height || !mounted) return;
    setState(() => _heights[index] = height);
  }

  /// Between the heights of the two pages in view, by how far between them
  /// the scroll is.
  double get _height {
    final page = _page;
    final lower = page.floor();
    final upper = page.ceil();
    final known = _heights[widget.controller.index] ?? 0;
    final from = _heights[lower] ?? _heights[upper] ?? known;
    final to = _heights[upper] ?? from;
    return lerpDouble(from, to, page - lower) ?? known;
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: _height,
      child: PageView(
        controller: _pages,
        // keeps the pages either side built, so they're measured before
        // they're swiped to
        allowImplicitScrolling: true,
        children: [
          for (final (index, child) in widget.children.indexed)
            // laid out at its natural height, not the view's
            OverflowBox(
              alignment: Alignment.topCenter,
              minHeight: 0,
              maxHeight: double.infinity,
              child: _MeasureSize(
                onChange: (size) => _measured(index, size.height),
                child: child,
              ),
            ),
        ],
      ),
    );
  }
}

/// Reports its child's size after each layout that changes it.
class _MeasureSize extends SingleChildRenderObjectWidget {
  const _MeasureSize({required this.onChange, super.child});

  final ValueChanged<Size> onChange;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderMeasureSize(onChange);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderMeasureSize renderObject,
  ) => renderObject.onChange = onChange;
}

class _RenderMeasureSize extends RenderProxyBox {
  _RenderMeasureSize(this.onChange);

  ValueChanged<Size> onChange;
  Size? _reported;

  @override
  void performLayout() {
    super.performLayout();
    final size = this.size;
    if (size == _reported) return;
    _reported = size;
    // can't change state mid-layout: report once this frame is done
    WidgetsBinding.instance.addPostFrameCallback((_) => onChange(size));
  }
}
