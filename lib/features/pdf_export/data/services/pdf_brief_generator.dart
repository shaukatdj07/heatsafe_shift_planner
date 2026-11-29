import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../../core/constants/app_strings.dart';
import '../../../../core/utils/app_date_formats.dart';
import '../../../../core/utils/number_text.dart';
import '../../../break_plan/domain/entities/risk_level.dart';
import '../../../break_plan/domain/entities/schedule_block.dart';
import '../../../forecast/domain/entities/weather_source.dart';
import '../../../shift_builder/domain/shift_time.dart';
import '../../../task_planner/domain/entities/plan_task.dart';
import '../../domain/entities/daily_brief.dart';
import '../../domain/services/brief_pdf_generator.dart';

class PdfBriefGenerator implements BriefPdfGenerator {
  static const double _margin = 28;

  static final PdfColor _cautionFill = PdfColor.fromInt(0xFFF3DFAE);
  static final PdfColor _highFill = PdfColor.fromInt(0xFFF0D5D1);
  static final PdfColor _headerFill = PdfColor.fromInt(0xFFD9D5C9);
  static final PdfColor _border = PdfColor.fromInt(0xFF4A5058);

  @override
  Future<Uint8List> generate(DailyBrief brief) async {
    final document = pw.Document(
      version: PdfVersion.pdf_1_4,
      title: 'Shift safety brief, ${brief.siteName}',
      author: AppStrings.appName,
      creator: AppStrings.appName,
    );
    final contentWidth = PdfPageFormat.a4.width - _margin * 2;
    document.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(_margin),
        build: (context) => pw.FittedBox(
          fit: pw.BoxFit.scaleDown,
          alignment: pw.Alignment.topLeft,
          child: pw.SizedBox(
            width: contentWidth,
            child: _content(brief),
          ),
        ),
      ),
    );
    return document.save();
  }

  pw.Widget _content(DailyBrief brief) {
    return pw.Column(
      mainAxisSize: pw.MainAxisSize.min,
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        _header(brief),
        _section('Hourly weather', _weatherTable(brief)),
        _section('Flagged hours', _flagged(brief)),
        _section('Task schedule', _taskTable(brief.tasks)),
        _section('Work and break blocks', _blockTable(brief)),
        _section('Hydration and rest prompts', _prompts(brief)),
        if (brief.notes.isNotEmpty) _section('Planning notes', _notes(brief)),
        _section('Thresholds used', _thresholds(brief)),
        _footer(brief),
      ],
    );
  }

  pw.TextStyle _style({double size = 9, bool bold = false}) {
    return pw.TextStyle(
      fontSize: size,
      fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
    );
  }

  pw.Widget _section(String title, pw.Widget child) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(top: 10),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(title, style: _style(size: 11, bold: true)),
          pw.SizedBox(height: 4),
          child,
        ],
      ),
    );
  }

  pw.Widget _header(DailyBrief brief) {
    final sourceVerb = brief.weatherSource == WeatherSource.manual ? 'entered' : 'fetched';
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text('SHIFT SAFETY BRIEF', style: _style(size: 18, bold: true)),
        pw.SizedBox(height: 4),
        pw.Text(
          'Site: ${brief.siteName}',
          style: _style(size: 11, bold: true),
        ),
        pw.Text(
          'Plan: ${brief.planName} (${brief.statusLabel})',
          style: _style(size: 10),
        ),
        pw.Text(
          'Date: ${AppDateFormats.date(brief.date)}, ${ShiftTime.format(brief.startMinutes)} to ${ShiftTime.format(brief.endMinutes)}',
          style: _style(size: 10),
        ),
        if (brief.crewNote != null)
          pw.Text('Crew note: ${brief.crewNote}', style: _style(size: 10)),
        pw.Text(
          'Weather source: ${brief.weatherSource.label}, $sourceVerb ${AppDateFormats.fetchedAt(brief.forecastFetchedAt)}',
          style: _style(size: 10),
        ),
        if (brief.isForecastStale)
          pw.Text(
            'Warning: this forecast is more than 24 hours old.',
            style: _style(size: 10, bold: true),
          ),
        pw.Text(
          'Work ${ShiftTime.duration(brief.totalWorkMinutes)}, breaks ${ShiftTime.duration(brief.totalBreakMinutes)}',
          style: _style(size: 10),
        ),
      ],
    );
  }

  pw.Widget _weatherTable(DailyBrief brief) {
    return _table(
      headers: const ['Hour', 'Temp (\u00B0C)', 'Humidity (%)', 'Wind (km/h)', 'Conditions', 'Level'],
      widths: const [1.3, 1, 1.1, 1.1, 2, 1.3],
      rows: [
        for (final hour in brief.hours)
          _Row(
            cells: [
              '${ShiftTime.format(hour.hourMinutes)} to ${ShiftTime.format(hour.hourMinutes + 60)}',
              _value(hour.temperature),
              _value(hour.humidity),
              _value(hour.windSpeed),
              hour.conditionLabel,
              hour.hasData ? hour.level.label : 'No data',
            ],
            fill: hour.hasData ? _fillFor(hour.level) : null,
          ),
      ],
    );
  }

  pw.Widget _flagged(DailyBrief brief) {
    if (!brief.hasWeatherData) {
      return pw.Text(
        'Hours cannot be rated without weather data.',
        style: _style(),
      );
    }
    final flagged = brief.flaggedHours;
    if (flagged.isEmpty) {
      return pw.Text(
        'No hours reach the configured caution levels.',
        style: _style(),
      );
    }
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        for (final hour in flagged)
          pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 2),
            child: pw.Text(
              '${ShiftTime.format(hour.hourMinutes)} to ${ShiftTime.format(hour.hourMinutes + 60)}, ${hour.level.label}: ${hour.reasons.join('; ')}',
              style: _style(bold: hour.level == RiskLevel.highCaution),
            ),
          ),
      ],
    );
  }

  pw.Widget _taskTable(List<PlanTask> tasks) {
    return _table(
      headers: const ['Task', 'Effort', 'Duration', 'Preferred window'],
      widths: const [3, 1.2, 1.2, 2],
      rows: [
        for (final task in tasks)
          _Row(
            cells: [
              task.name,
              task.effort.label,
              ShiftTime.duration(task.durationMinutes),
              task.window == null
                  ? 'None'
                  : '${ShiftTime.format(task.window!.startMinutes)} to ${ShiftTime.format(task.window!.endMinutes)}',
            ],
          ),
      ],
    );
  }

  pw.Widget _blockTable(DailyBrief brief) {
    return _table(
      headers: const ['Time', 'Block', 'Task or reason', 'Effort', 'Level'],
      widths: const [1.6, 1, 3.4, 1.1, 1.3],
      rows: [
        for (final block in brief.blocks)
          _Row(
            cells: [
              '${ShiftTime.format(block.startMinutes)} to ${ShiftTime.format(block.endMinutes)}',
              block.isRest ? 'Break' : 'Work',
              _blockDetail(block),
              block.effort?.label ?? '-',
              block.risk.label,
            ],
            fill: _fillFor(block.risk),
          ),
      ],
    );
  }

  String _blockDetail(ScheduleBlock block) {
    if (block.isWork) return block.taskName ?? 'Work';
    final reason = block.reason ?? 'Rest break';
    return block.isEdited ? '$reason (edited, ${block.durationMinutes} min)' : reason;
  }

  pw.Widget _prompts(DailyBrief brief) {
    if (brief.prompts.isEmpty) {
      return pw.Text('No prompts for this shift.', style: _style());
    }
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        for (final prompt in brief.prompts)
          pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 2),
            child: pw.Text(
              '${ShiftTime.format(prompt.timeMinutes)}  ${prompt.text}',
              style: _style(),
            ),
          ),
      ],
    );
  }

  pw.Widget _notes(DailyBrief brief) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        for (final note in brief.notes)
          pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 2),
            child: pw.Text(note, style: _style()),
          ),
      ],
    );
  }

  pw.Widget _thresholds(DailyBrief brief) {
    final profile = brief.profile;
    final rules = profile.breakRules;
    final lines = [
      'Policy: ${profile.policyName}',
      'Temperature: caution at ${NumberText.compact(profile.temperatureCaution)} \u00B0C, high caution at ${NumberText.compact(profile.temperatureHigh)} \u00B0C',
      'Humidity: caution at ${NumberText.compact(profile.humidityCaution)} %',
      'Wind limit: ${NumberText.compact(profile.windLimit)} km/h',
      'Rest per hour of work: light ${rules.lightMinutes} min, moderate ${rules.moderateMinutes} min, heavy ${rules.heavyMinutes} min',
      'Extra rest per hour: caution ${rules.cautionExtraMinutes} min, high caution ${rules.highCautionExtraMinutes} min',
      'These values were set by the supervisor. They are not a standard.',
    ];
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        for (final line in lines)
          pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 1),
            child: pw.Text(line, style: _style()),
          ),
      ],
    );
  }

  pw.Widget _footer(DailyBrief brief) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(top: 12),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          if (brief.requiresAttribution)
            pw.Text(AppStrings.weatherAttribution, style: _style(size: 8)),
          pw.Text(
            'Weather data is not a heat stress assessment.',
            style: _style(size: 8, bold: true),
          ),
          pw.Text(AppStrings.planningDisclaimer, style: _style(size: 8)),
          pw.Text(
            'Generated ${AppDateFormats.fetchedAt(brief.generatedAt)}',
            style: _style(size: 8),
          ),
        ],
      ),
    );
  }

  PdfColor? _fillFor(RiskLevel level) {
    switch (level) {
      case RiskLevel.normal:
        return null;
      case RiskLevel.caution:
        return _cautionFill;
      case RiskLevel.highCaution:
        return _highFill;
    }
  }

  String _value(double? value) =>
      value == null ? '-' : NumberText.oneDecimal(value);

  pw.Widget _table({
    required List<String> headers,
    required List<double> widths,
    required List<_Row> rows,
  }) {
    return pw.Table(
      border: pw.TableBorder.all(color: _border, width: 0.5),
      columnWidths: {
        for (var i = 0; i < widths.length; i++) i: pw.FlexColumnWidth(widths[i]),
      },
      children: [
        pw.TableRow(
          decoration: pw.BoxDecoration(color: _headerFill),
          children: [for (final header in headers) _cell(header, bold: true)],
        ),
        for (final row in rows)
          pw.TableRow(
            decoration: row.fill == null ? null : pw.BoxDecoration(color: row.fill),
            children: [for (final cell in row.cells) _cell(cell)],
          ),
      ],
    );
  }

  pw.Widget _cell(String text, {bool bold = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 3, vertical: 2),
      child: pw.Text(text, style: _style(size: 8.5, bold: bold)),
    );
  }
}

class _Row {
  const _Row({required this.cells, this.fill});

  final List<String> cells;
  final PdfColor? fill;
}
