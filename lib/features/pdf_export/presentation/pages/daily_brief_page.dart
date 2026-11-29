import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:printing/printing.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/services/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/error_banner.dart';
import '../../../../core/widgets/primary_button.dart';
import '../cubit/daily_brief_args.dart';
import '../cubit/daily_brief_cubit.dart';
import '../cubit/daily_brief_state.dart';

class DailyBriefPage extends StatelessWidget {
  const DailyBriefPage({super.key});

  static Route<void> route(BuildContext context, DailyBriefArgs args) {
    return MaterialPageRoute<void>(
      builder: (_) => BlocProvider<DailyBriefCubit>(
        create: (_) => sl<DailyBriefCubit>(param1: args),
        child: const DailyBriefPage(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Daily brief')),
      body: SafeArea(
        child: BlocBuilder<DailyBriefCubit, DailyBriefState>(
          builder: (context, state) {
            switch (state.status) {
              case DailyBriefStatus.loading:
                return const Center(child: CircularProgressIndicator());
              case DailyBriefStatus.failed:
                return EmptyState(
                  icon: Icons.picture_as_pdf_outlined,
                  title: 'The brief cannot be exported yet',
                  message: state.errorMessage ?? 'Try again.',
                  action: FilledButton(
                    onPressed: () => context.read<DailyBriefCubit>().load(),
                    child: const Text('Retry'),
                  ),
                );
              case DailyBriefStatus.ready:
                return _Ready(state: state);
            }
          },
        ),
      ),
    );
  }
}

class _Ready extends StatelessWidget {
  const _Ready({required this.state});

  final DailyBriefState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<DailyBriefCubit>();
    final bytes = state.bytes!;
    return Column(
      children: [
        if (state.actionError != null)
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: ErrorBanner(
              message: state.actionError!,
              actionLabel: 'Dismiss',
              onAction: cubit.clearActionError,
            ),
          ),
        Expanded(
          child: PdfPreview(
            build: (_) async => bytes,
            useActions: false,
            allowPrinting: false,
            allowSharing: false,
            canChangePageFormat: false,
            canChangeOrientation: false,
            canDebug: false,
            dynamicLayout: false,
            scrollViewDecoration: const BoxDecoration(color: AppColors.surfaceStrong),
            pdfPreviewPageDecoration: const BoxDecoration(
              color: Color(0xFFFCFBF8),
              border: Border.fromBorderSide(BorderSide(color: AppColors.border)),
              borderRadius: BorderRadius.all(Radius.circular(4)),
            ),
            loadingWidget: const CircularProgressIndicator(),
            onError: (context, error) => Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Text(
                'The preview could not be shown. You can still share or print the PDF.',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: state.isBusy ? null : cubit.printBrief,
                  icon: const Icon(Icons.print_outlined),
                  label: const Text('Print'),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: PrimaryButton(
                  label: 'Export or share PDF',
                  icon: Icons.ios_share,
                  isBusy: state.isBusy,
                  onPressed: state.isBusy ? null : cubit.share,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
