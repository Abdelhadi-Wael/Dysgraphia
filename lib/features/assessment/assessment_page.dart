import 'dart:io';

import '../../core/audio/app_audio.dart';

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/widgets/fit_or_scroll.dart';

import '../../core/models/guide_geometry.dart';
import '../../core/theme/khatty_theme.dart';
import '../../core/widgets/khatty_components.dart';
import '../../core/widgets/khatty_mascot.dart';
import '../canvas/drawing_preview.dart';
import '../canvas/writing_canvas.dart';
import '../canvas/writing_controller.dart';
import '../canvas/writing_shortcuts.dart';
import '../export/drawing_exporter.dart';
import 'assessment_result.dart';
import 'assessment_scorer.dart';
import 'assessment_task.dart';

/// Runs the handwriting check task by task, then saves everything as one
/// JSON file. Recording only: scoring comes later.
class AssessmentPage extends StatefulWidget {
  AssessmentPage({
    super.key,
    this.participant,
    List<AssessmentTask>? tasks,
    this.exporter,
    this.onSaved,
  }) : tasks = tasks ?? defaultAssessmentTasks;

  final String? participant;
  final List<AssessmentTask> tasks;
  final DrawingExporter? exporter;

  /// Called once at the end with the result and the exported file (null if
  /// writing the file failed).
  final void Function(AssessmentResult result, File? file)? onSaved;

  @override
  State<AssessmentPage> createState() => _AssessmentPageState();
}

class _AssessmentPageState extends State<AssessmentPage> {
  late final _exporter = widget.exporter ?? DrawingExporter();
  final _results = <TaskResult>[];
  var _controller = WritingController();
  var _index = 0;
  var _startedAt = DateTime.now();
  File? _savedFile;
  Object? _saveError;

  bool get _finished => _index >= widget.tasks.length;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _sayTask());
  }

  /// Reads the current task aloud, with the text to copy if there is one.
  void _sayTask() {
    if (!mounted) return;
    final audio = AppAudioScope.of(context);
    if (_finished) {
      audio.play(Sfx.success);
      audio.say('Handwriting check complete. Well done!');
      return;
    }
    final t = widget.tasks[_index];
    audio.say(
      t.modelText == null ? t.instruction : '${t.instruction}: ${t.modelText}',
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _next() async {
    _results.add(
      TaskResult(
        task: widget.tasks[_index],
        startedAt: _startedAt,
        duration: DateTime.now().difference(_startedAt),
        drawing: _controller.drawing,
      ),
    );
    // A fresh controller per task, so undo can't reach the previous task.
    final old = _controller;
    setState(() {
      _controller = WritingController();
      _index++;
      _startedAt = DateTime.now();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());

    _sayTask();
    if (_finished) await _save();
  }

  Future<void> _save() async {
    final result = AssessmentResult(
      tasks: _results,
      participant: widget.participant,
    );
    final score = const AssessmentScorer().score(result);
    File? file;
    try {
      file = await _exporter.saveJson(
        DrawingExporter.fileStem(
          'assessment_${widget.participant ?? 'anon'}',
          result.createdAt,
        ),
        {...result.toJson(), 'indicators': score.toJson()},
      );
      if (mounted) setState(() => _savedFile = file);
    } catch (e) {
      if (mounted) setState(() => _saveError = e);
    }
    widget.onSaved?.call(result, file);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Handwriting check'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(8),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 2),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: _index / widget.tasks.length,
                minHeight: 6,
                backgroundColor: KhattyColors.primarySoft,
                color: KhattyColors.primary,
              ),
            ),
          ),
        ),
      ),
      body: Padding(
        padding: EdgeInsets.all(pagePadding(context)),
        child: _finished
            ? _buildSummary(context)
            // Scrolls on short screens (phone in landscape).
            : FitOrScroll(
                minHeight: ExerciseHeights.check,
                child: _buildTask(context),
              ),
      ),
    );
  }

  Widget _buildTask(BuildContext context) {
    final task = widget.tasks[_index];
    final text = Theme.of(context).textTheme;
    final isLast = _index == widget.tasks.length - 1;

    return WritingShortcuts(
      controller: _controller,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              KhattyPillBadge(
                label: 'Task ${_index + 1} of ${widget.tasks.length}',
                background: KhattyColors.primarySoft,
                foreground: KhattyColors.primaryDark,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            task.instruction,
            style: text.headlineSmall?.copyWith(color: KhattyColors.childInk),
          ),
          const SizedBox(height: 10),
          if (task.modelText != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              decoration: BoxDecoration(
                color: KhattyColors.childPaper,
                borderRadius: BorderRadius.circular(KhattyRadii.card),
                border: Border.all(color: KhattyColors.surfaceBorder),
              ),
              child: Text(
                task.modelText!,
                key: const Key('model-text'),
                style: text.displaySmall?.copyWith(
                  color: KhattyColors.childInk,
                ),
              ),
            ),
          if (task.modelDrawing != null)
            Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: KhattyColors.childPaper,
                  borderRadius: BorderRadius.circular(KhattyRadii.card),
                  border: Border.all(color: KhattyColors.surfaceBorder),
                ),
                child: SizedBox(
                  key: const Key('model-drawing'),
                  width: 340,
                  height: 64,
                  child: DrawingPreview(drawing: task.modelDrawing!),
                ),
              ),
            ),
          const SizedBox(height: 10),
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) {
                // Make the line small enough that the task fits on it.
                final maxUnit = box.maxWidth / task.requiredWidthUnits;
                final height = math.min(
                  box.maxHeight,
                  GuideGeometry.heightForUnit(maxUnit),
                );
                return Align(
                  alignment: Alignment.topCenter,
                  child: SizedBox(
                    height: height,
                    child: Card(
                      color: KhattyColors.canvasPaper,
                      clipBehavior: Clip.antiAlias,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(KhattyRadii.canvas),
                        side: BorderSide(
                          color: KhattyColors.primary.withValues(alpha: 0.45),
                          width: 2,
                        ),
                      ),
                      child: WritingCanvas(
                        key: const Key('writing-canvas'),
                        controller: _controller,
                        showGuides: task.showGuides,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          ListenableBuilder(
            listenable: _controller,
            builder: (context, _) => Row(
              children: [
                IconButton(
                  tooltip: 'Undo (Ctrl+Z)',
                  icon: const Icon(Icons.undo),
                  onPressed: _controller.canUndo ? _controller.undo : null,
                ),
                IconButton(
                  tooltip: 'Redo (Ctrl+Shift+Z)',
                  icon: const Icon(Icons.redo),
                  onPressed: _controller.canRedo ? _controller.redo : null,
                ),
                IconButton(
                  tooltip: 'Clear',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: _controller.isEmpty ? null : _controller.clear,
                ),
                const Spacer(),
                FilledButton(
                  onPressed: _next,
                  child: Text(
                    _controller.drawing.isEmpty
                        ? 'Skip'
                        : (isLast ? 'Finish' : 'Next'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummary(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 540),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.symmetric(vertical: 8),
          children: [
            KhattyPastelCard(
              background: KhattyColors.starSoft,
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  const QalloumMascot(pose: QalloumPose.celebrate, height: 84),
                  const SizedBox(height: 10),
                  Text(
                    'Handwriting check complete',
                    style: text.headlineSmall?.copyWith(
                      color: KhattyColors.childInk,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            KhattyPastelCard(
              background: KhattyColors.surfaceCard,
              borderColor: KhattyColors.surfaceBorder,
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                children: [
                  for (var i = 0; i < _results.length; i++) ...[
                    if (i > 0) const Divider(height: 1),
                    ListTile(
                      title: Text(_results[i].task.instruction),
                      trailing: KhattyPillBadge(
                        label: _results[i].skipped
                            ? 'skipped'
                            : '${(_results[i].duration.inMilliseconds / 1000).toStringAsFixed(1)} s',
                        background: _results[i].skipped
                            ? KhattyColors.amberSoft
                            : KhattyColors.successSoft,
                        foreground: _results[i].skipped
                            ? KhattyColors.riskModerate
                            : KhattyColors.success,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 10),
            Text(
              _saveError != null
                  ? 'Could not save: $_saveError'
                  : _savedFile != null
                  ? 'Saved to ${_savedFile!.path}'
                  : 'Saving…',
              key: const Key('save-status'),
              textAlign: TextAlign.center,
              style: text.bodySmall,
            ),
            const SizedBox(height: 16),
            Center(
              child: FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Back to start'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
