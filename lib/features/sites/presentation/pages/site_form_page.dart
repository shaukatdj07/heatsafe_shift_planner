import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/services/injection.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/error_banner.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/reveal.dart';
import '../../../../core/widgets/section_header.dart';
import '../../domain/entities/place_result.dart';
import '../../domain/entities/site.dart';
import '../../domain/validators/site_validators.dart';
import '../cubit/place_search_cubit.dart';
import '../cubit/site_cubit.dart';
import '../widgets/place_search_section.dart';

class SiteFormPage extends StatefulWidget {
  const SiteFormPage({this.site, super.key});

  final Site? site;

  static Route<Site> route(BuildContext context, {Site? site}) {
    final cubit = context.read<SiteCubit>();
    return MaterialPageRoute<Site>(
      builder: (_) => MultiBlocProvider(
        providers: [
          BlocProvider<SiteCubit>.value(value: cubit),
          BlocProvider<PlaceSearchCubit>(
            create: (_) => sl<PlaceSearchCubit>(),
          ),
        ],
        child: SiteFormPage(site: site),
      ),
    );
  }

  @override
  State<SiteFormPage> createState() => _SiteFormPageState();
}

class _SiteFormPageState extends State<SiteFormPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _latitude;
  late final TextEditingController _longitude;
  String? _timezone;

  bool get _isEditing => widget.site != null;

  @override
  void initState() {
    super.initState();
    final site = widget.site;
    _name = TextEditingController(text: site?.name ?? '');
    _latitude = TextEditingController(text: site?.latitude.toString() ?? '');
    _longitude = TextEditingController(text: site?.longitude.toString() ?? '');
    _timezone = site?.timezone;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<SiteCubit>().clearSaveError();
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _latitude.dispose();
    _longitude.dispose();
    super.dispose();
  }

  void _applyPlace(PlaceResult place) {
    setState(() {
      if (_name.text.trim().isEmpty) _name.text = place.name;
      _latitude.text = place.latitude.toString();
      _longitude.text = place.longitude.toString();
      _timezone = place.timezone ?? _timezone;
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final latitude = SiteValidators.parseCoordinate(_latitude.text);
    final longitude = SiteValidators.parseCoordinate(_longitude.text);
    if (latitude == null || longitude == null) return;

    final cubit = context.read<SiteCubit>();
    final site = widget.site;
    final saved = site == null
        ? await cubit.createSite(
            name: _name.text,
            latitude: latitude,
            longitude: longitude,
            timezone: _timezone,
          )
        : await cubit.updateSite(
            site.copyWith(
              name: _name.text,
              latitude: latitude,
              longitude: longitude,
              timezone: _timezone,
            ),
          );
    if (saved != null && mounted) {
      Navigator.of(context).pop(site == null ? saved : null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isSaving = context.select((SiteCubit cubit) => cubit.state.isSaving);
    final saveError =
        context.select((SiteCubit cubit) => cubit.state.saveError);
    const decimalKeyboard =
        TextInputType.numberWithOptions(decimal: true, signed: true);

    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? 'Edit site' : 'Add site')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: AppSpacing.maxContentWidth),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (saveError != null) ...[
                      ErrorBanner(message: saveError),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    Reveal(child: PlaceSearchSection(onSelected: _applyPlace)),
                    const SizedBox(height: AppSpacing.xl),
                    const SectionHeader(title: 'Site details'),
                    AppTextField(
                      controller: _name,
                      label: 'Site name',
                      //prefixIcon: Icons.badge_outlined,
                      enabled: !isSaving,
                      textInputAction: TextInputAction.next,
                      validator: SiteValidators.name,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppTextField(
                      controller: _latitude,
                      label: 'Latitude',
                     // prefixIcon: Icons.swap_vert,
                      helperText: 'Between -90 and 90.',
                      enabled: !isSaving,
                      keyboardType: decimalKeyboard,
                      textInputAction: TextInputAction.next,
                      validator: SiteValidators.latitude,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppTextField(
                      controller: _longitude,
                      label: 'Longitude',
                     // prefixIcon: Icons.swap_horiz,
                      helperText: 'Between -180 and 180.',
                      enabled: !isSaving,
                      keyboardType: decimalKeyboard,
                      textInputAction: TextInputAction.done,
                      validator: SiteValidators.longitude,
                      onSubmitted: (_) => _submit(),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    PrimaryButton(
                      label: 'Save site',
                      isBusy: isSaving,
                      onPressed: _submit,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
