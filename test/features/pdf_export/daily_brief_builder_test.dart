import 'package:flutter_test/flutter_test.dart';
import 'package:heatsafe_shift/core/errors/failures.dart';
import 'package:heatsafe_shift/features/break_plan/domain/entities/risk_level.dart';
import 'package:heatsafe_shift/features/forecast/domain/entities/weather_source.dart';
import 'package:heatsafe_shift/features/pdf_export/domain/daily_brief_builder.dart';
import 'package:heatsafe_shift/features/task_planner/domain/entities/effort_level.dart';

import 'support.dart';

void main() {
  final plan = briefPlan();
  final tasks = [
    briefTask('a', 120, EffortLevel.heavy, 0),
    briefTask('b', 90, EffortLevel.light, 1),
  ];
  final now = DateTime(2026, 11, 10, 9);

  test('refuses to build without a saved break plan', () {
    expect(
      () => DailyBriefBuilder.build(
        plan: plan,
        siteName: 'Block C',
        tasks: tasks,
        blocks: const [],
        profile: briefProfile(),
        snapshot: briefSnapshot(),
        now: now,
      ),
      throwsA(isA<ValidationFailure>()),
    );
  });

  test('refuses to build when tasks changed after the plan was saved', () {
    final snapshot = briefSnapshot();
    final blocks = briefBlocks(plan, tasks, snapshot);
    final changed = [...tasks, briefTask('c', 30, EffortLevel.light, 2)];
    expect(
      () => DailyBriefBuilder.build(
        plan: plan,
        siteName: 'Block C',
        tasks: changed,
        blocks: blocks,
        profile: briefProfile(),
        snapshot: snapshot,
        now: now,
      ),
      throwsA(isA<ValidationFailure>()),
    );
  });

  test('refuses to build without a weather source and time', () {
    final blocks = briefBlocks(plan, tasks, briefSnapshot());
    expect(
      () => DailyBriefBuilder.build(
        plan: plan,
        siteName: 'Block C',
        tasks: tasks,
        blocks: blocks,
        profile: briefProfile(),
        snapshot: null,
        now: now,
      ),
      throwsA(isA<ValidationFailure>()),
    );
  });

  group('built brief', () {
    final snapshot = briefSnapshot();
    final blocks = briefBlocks(plan, tasks, snapshot);
    final brief = DailyBriefBuilder.build(
      plan: plan,
      siteName: 'Block C',
      tasks: tasks,
      blocks: blocks,
      profile: briefProfile(),
      snapshot: snapshot,
      now: now,
    );

    test('carries site, source and fetch time', () {
      expect(brief.siteName, 'Block C');
      expect(brief.weatherSource, WeatherSource.openMeteo);
      expect(brief.forecastFetchedAt, snapshot.fetchedAt);
      expect(brief.requiresAttribution, isTrue);
      expect(brief.isForecastStale, isFalse);
    });

    test('has one weather row per shift hour with rated levels', () {
      expect(brief.hours, hasLength(8));
      expect(brief.hours.first.temperature, 29.5);
      expect(brief.hours.first.conditionLabel, 'Mainly clear');
      final noon = brief.hours.firstWhere((hour) => hour.hourMinutes == 720);
      expect(noon.level, RiskLevel.highCaution);
      expect(brief.flaggedHours.map((hour) => hour.hourMinutes), contains(720));
    });

    test('lists prompts in time order without duplicates', () {
      final times = brief.prompts.map((prompt) => prompt.timeMinutes).toList();
      final sorted = [...times]..sort();
      expect(times, sorted);
      final keys = brief.prompts.map((p) => '${p.timeMinutes}|${p.text}').toSet();
      expect(keys, hasLength(brief.prompts.length));
      expect(brief.prompts, isNotEmpty);
    });

    test('reports work and break totals from the blocks', () {
      expect(brief.totalWorkMinutes, 210);
      expect(brief.totalBreakMinutes, greaterThan(0));
    });
  });

  test('marks an old Open-Meteo forecast as stale but never a manual one', () {
    final old = DateTime(2026, 11, 8, 6);
    final stale = briefSnapshot(fetchedAt: old);
    final manual = briefSnapshot(source: WeatherSource.manual, fetchedAt: old);
    final staleBrief = DailyBriefBuilder.build(
      plan: plan,
      siteName: null,
      tasks: tasks,
      blocks: briefBlocks(plan, tasks, stale),
      profile: briefProfile(),
      snapshot: stale,
      now: now,
    );
    final manualBrief = DailyBriefBuilder.build(
      plan: plan,
      siteName: null,
      tasks: tasks,
      blocks: briefBlocks(plan, tasks, manual),
      profile: briefProfile(),
      snapshot: manual,
      now: now,
    );
    expect(staleBrief.isForecastStale, isTrue);
    expect(staleBrief.siteName, 'Unknown site');
    expect(manualBrief.isForecastStale, isFalse);
    expect(manualBrief.requiresAttribution, isFalse);
  });

  test('a forecast that does not cover the shift still builds, without data', () {
    final snapshot = briefSnapshot(firstHour: 20, lastHour: 22);
    final brief = DailyBriefBuilder.build(
      plan: plan,
      siteName: 'Block C',
      tasks: tasks,
      blocks: briefBlocks(plan, tasks, snapshot),
      profile: briefProfile(),
      snapshot: snapshot,
      now: now,
    );
    expect(brief.hasWeatherData, isFalse);
    expect(brief.flaggedHours, isEmpty);
  });
}
