import 'package:diatar_common/diatar_common.dart';
import 'package:flutter/material.dart';

import '../l10n/l10n.dart';

class CameraViewDock extends StatefulWidget {
  const CameraViewDock({
    super.key,
    required this.content,
    required this.camera,
    required this.heightRatio,
    required this.onHeightRatioChanged,
  });

  static const double _splitterHeight = 16;
  static const double _minCameraHeight = 90;
  static const double _minContentHeight = 220;

  static bool canFit(double height) =>
      height >= _minContentHeight + _splitterHeight + _minCameraHeight;

  final Widget content;
  final Widget? camera;
  final double heightRatio;
  final ValueChanged<double> onHeightRatioChanged;

  @override
  State<CameraViewDock> createState() => _CameraViewDockState();
}

class _CameraViewDockState extends State<CameraViewDock> {
  double? _dragHeight;

  @override
  void didUpdateWidget(CameraViewDock oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.camera == null) _dragHeight = null;
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final Widget? camera = CameraViewDock.canFit(constraints.maxHeight)
          ? widget.camera
          : null;
      final double availableHeight =
          constraints.maxHeight - CameraViewDock._splitterHeight;
      final double maxCameraHeight =
          availableHeight - CameraViewDock._minContentHeight;
      double clampHeight(double height) =>
          height.clamp(CameraViewDock._minCameraHeight, maxCameraHeight);

      final double cameraHeight = camera == null
          ? 0
          : clampHeight(_dragHeight ?? widget.heightRatio * availableHeight);

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: widget.content),
          if (camera != null) ...[
            MouseRegion(
              cursor: SystemMouseCursors.resizeRow,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onVerticalDragUpdate: (details) {
                  final double currentHeight = _dragHeight ?? cameraHeight;
                  final double nextHeight = clampHeight(
                    currentHeight - details.delta.dy,
                  );
                  if (nextHeight != currentHeight) {
                    setState(() => _dragHeight = nextHeight);
                  }
                },
                onVerticalDragEnd: (_) {
                  final double? dragHeight = _dragHeight;
                  if (dragHeight != null) {
                    setState(() => _dragHeight = null);
                    widget.onHeightRatioChanged(
                      clampHeight(dragHeight) / availableHeight,
                    );
                  }
                },
                onVerticalDragCancel: () => setState(() => _dragHeight = null),
                child: const SizedBox(
                  height: CameraViewDock._splitterHeight,
                  child: Center(child: Divider(height: 2, thickness: 2)),
                ),
              ),
            ),
            SizedBox(height: cameraHeight, child: camera),
          ],
        ],
      );
    },
  );
}

class CameraViewPlacementButton extends StatelessWidget {
  const CameraViewPlacementButton({
    super.key,
    required this.placement,
    required this.onSelected,
  });

  final CameraViewPlacement placement;
  final ValueChanged<CameraViewPlacement> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return PopupMenuButton<CameraViewPlacement>(
      tooltip: l10n.cameraViewPlacement,
      icon: const Icon(Icons.space_dashboard_outlined, size: 18),
      onSelected: onSelected,
      itemBuilder: (context) => [
        for (final option in CameraViewPlacement.values)
          CheckedPopupMenuItem(
            value: option,
            checked: option == placement,
            child: Text(switch (option) {
              CameraViewPlacement.floating => l10n.cameraViewFloating,
              CameraViewPlacement.dockLeft => l10n.cameraViewDockLeft,
              CameraViewPlacement.dockRight => l10n.cameraViewDockRight,
            }),
          ),
      ],
    );
  }
}
