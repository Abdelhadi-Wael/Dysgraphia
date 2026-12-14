import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

/// Poses of the Khatty mascot Qalloum (قَلّوم), exported from Figma.
enum QalloumPose { idle, wave, celebrate }

/// Renders the Qalloum owl mascot SVG at its native 240:260 aspect ratio.
class QalloumMascot extends StatelessWidget {
  const QalloumMascot({
    super.key,
    this.pose = QalloumPose.idle,
    this.height = 96,
  });

  final QalloumPose pose;
  final double height;

  String get _asset => switch (pose) {
    QalloumPose.idle => 'assets/mascot/qalloum_default.svg',
    QalloumPose.wave => 'assets/mascot/qalloum_wave.svg',
    QalloumPose.celebrate => 'assets/mascot/qalloum_celebrate.svg',
  };

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: height * (240 / 260),
      child: SvgPicture.asset(
        _asset,
        fit: BoxFit.contain,
        excludeFromSemantics: true,
      ),
    );
  }
}
