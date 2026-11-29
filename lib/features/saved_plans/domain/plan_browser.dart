import '../../shift_builder/domain/entities/shift_plan.dart';
import '../../shift_builder/domain/shift_time.dart';
import 'entities/plan_filter.dart';
import 'entities/plan_group.dart';

abstract final class PlanBrowser {
  static const String unknownSiteName = 'Unknown site';

  static List<PlanGroup> group({
    required List<ShiftPlan> plans,
    required PlanFilter filter,
    required Map<String, String> siteNames,
    required String Function(DateTime date) dateLabel,
  }) {
    final bySite = <String, List<ShiftPlan>>{};
    for (final plan in plans) {
      final siteName = siteNames[plan.siteId] ?? unknownSiteName;
      if (!matches(plan, filter, siteName, dateLabel)) continue;
      bySite.putIfAbsent(plan.siteId, () => <ShiftPlan>[]).add(plan);
    }
    final groups = [
      for (final entry in bySite.entries)
        PlanGroup(
          siteId: entry.key,
          siteName: siteNames[entry.key] ?? unknownSiteName,
          isKnownSite: siteNames.containsKey(entry.key),
          plans: entry.value,
        ),
    ];
    groups.sort(_compareGroups);
    return groups;
  }

  static bool matches(
    ShiftPlan plan,
    PlanFilter filter,
    String siteName,
    String Function(DateTime date) dateLabel,
  ) {
    if (filter.siteId != null && plan.siteId != filter.siteId) return false;
    if (filter.status != null && plan.status != filter.status) return false;
    if (!_inRange(plan.date, filter)) return false;
    final needle = filter.query.trim().toLowerCase();
    if (needle.isEmpty) return true;
    final haystacks = [
      plan.name,
      siteName,
      dateLabel(plan.date),
      ShiftTime.dateKey(plan.date),
    ];
    return haystacks.any((text) => text.toLowerCase().contains(needle));
  }

  static bool _inRange(DateTime date, PlanFilter filter) {
    final from = filter.from;
    final to = filter.to;
    if (from == null || to == null) return true;
    final day = DateTime(date.year, date.month, date.day);
    final start = DateTime(from.year, from.month, from.day);
    final end = DateTime(to.year, to.month, to.day);
    return !day.isBefore(start) && !day.isAfter(end);
  }

  static int _compareGroups(PlanGroup a, PlanGroup b) {
    if (a.isKnownSite != b.isKnownSite) return a.isKnownSite ? -1 : 1;
    return a.siteName.toLowerCase().compareTo(b.siteName.toLowerCase());
  }
}
