import 'package:flutter/material.dart';

import '../../forecast/presentation/pages/forecast_overview_page.dart';
import '../domain/entities/site.dart';
import 'pages/site_form_page.dart';

abstract final class SiteNavigation {
  static Future<void> add(BuildContext context) async {
    final created = await Navigator.of(context).push<Site>(SiteFormPage.route(context));
    if (created != null && context.mounted) {
      await Navigator.of(context).push(ForecastOverviewPage.route(context, created));
    }
  }

  static Future<void> edit(BuildContext context, Site site) async {
    await Navigator.of(context).push<Site>(SiteFormPage.route(context, site: site));
  }

  static Future<void> openForecast(BuildContext context, Site site) async {
    await Navigator.of(context).push(ForecastOverviewPage.route(context, site));
  }
}
