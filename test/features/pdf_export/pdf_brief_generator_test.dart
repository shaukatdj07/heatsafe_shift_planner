import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:heatsafe_shift/features/pdf_export/data/services/pdf_brief_generator.dart';
import 'package:heatsafe_shift/features/pdf_export/domain/daily_brief_builder.dart';
import 'package:heatsafe_shift/features/pdf_export/domain/entities/daily_brief.dart';
import 'package:heatsafe_shift/features/task_planner/domain/entities/effort_level.dart';

import 'support.dart';

int _pageCount(List<int> bytes) {
  final text = latin1.decode(bytes, allowInvalid: true);
  return RegExp(r'/Type\s*/Page(?![A-Za-z])').allMatches(text).length;
}

DailyBrief _brief({required int taskCount, required int start, required int end}) {
  final plan = briefPlan(start: start, end: end);
  final tasks = [
    for (var i = 0; i < taskCount; i++)
      briefTask('t$i', 30, i.isEven ? EffortLevel.heavy : EffortLevel.light, i),
  ];
  final snapshot = briefSnapshot(firstHour: 0, lastHour: 23);
  return DailyBriefBuilder.build(
    plan: plan,
    siteName: 'Block C',
    tasks: tasks,
    blocks: briefBlocks(plan, tasks, snapshot),
    profile: briefProfile(),
    snapshot: snapshot,
    now: DateTime(2026, 11, 10, 9),
  );
}

void main() {
  final generator = PdfBriefGenerator();

  test('creates a PDF document for a normal shift', () async {
    final bytes = await generator.generate(_brief(taskCount: 4, start: 420, end: 900));
    expect(latin1.decode(bytes.sublist(0, 5)), '%PDF-');
    expect(_pageCount(bytes), 1);
  });

  test('keeps a very full shift on a single page', () async {
    final bytes = await generator.generate(_brief(taskCount: 30, start: 0, end: 1440));
    expect(_pageCount(bytes), 1);
  });
}
