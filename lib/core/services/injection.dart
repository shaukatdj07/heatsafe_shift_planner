import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get_it/get_it.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/datasources/local/app_database.dart';
import '../../features/actual_conditions/data/datasources/actual_condition_local_data_source.dart';
import '../../features/actual_conditions/data/repositories/actual_condition_repository_impl.dart';
import '../../features/actual_conditions/data/repositories/tolerance_repository_impl.dart';
import '../../features/actual_conditions/domain/repositories/actual_condition_repository.dart';
import '../../features/actual_conditions/domain/repositories/tolerance_repository.dart';
import '../../features/actual_conditions/presentation/cubit/actual_conditions_args.dart';
import '../../features/actual_conditions/presentation/cubit/actual_conditions_cubit.dart';
import '../../features/authentication/data/datasources/firebase_auth_data_source.dart';
import '../../features/pdf_export/data/services/pdf_brief_generator.dart';
import '../../features/pdf_export/data/services/printing_brief_output.dart';
import '../../features/pdf_export/domain/services/brief_output.dart';
import '../../features/pdf_export/domain/services/brief_pdf_generator.dart';
import '../../features/pdf_export/presentation/cubit/daily_brief_args.dart';
import '../../features/pdf_export/presentation/cubit/daily_brief_cubit.dart';
import '../../features/authentication/data/repositories/auth_repository_impl.dart';
import '../../features/authentication/domain/repositories/auth_repository.dart';
import '../../features/authentication/presentation/cubit/auth_cubit.dart';
import '../../features/authentication/presentation/cubit/onboarding_cubit.dart';
import '../../features/alert_settings/data/datasources/alert_profile_local_data_source.dart';
import '../../features/alert_settings/data/datasources/alert_profile_remote_data_source.dart';
import '../../features/alert_settings/data/repositories/alert_profile_repository_impl.dart';
import '../../features/alert_settings/domain/repositories/alert_profile_repository.dart';
import '../../features/alert_settings/presentation/cubit/alert_settings_cubit.dart';
import '../../features/break_plan/data/datasources/time_block_local_data_source.dart';
import '../../features/break_plan/data/repositories/time_block_repository_impl.dart';
import '../../features/break_plan/domain/repositories/time_block_repository.dart';
import '../../features/break_plan/presentation/cubit/break_plan_args.dart';
import '../../features/break_plan/presentation/cubit/break_plan_cubit.dart';
import '../../features/forecast/data/datasources/forecast_local_data_source.dart';
import '../../features/forecast/data/datasources/forecast_remote_data_source.dart';
import '../../features/forecast/data/repositories/forecast_repository_impl.dart';
import '../../features/forecast/domain/repositories/forecast_repository.dart';
import '../../features/forecast/presentation/cubit/forecast_cubit.dart';
import '../../features/forecast/presentation/cubit/manual_weather_cubit.dart';
import '../../features/saved_plans/presentation/cubit/saved_plans_cubit.dart';
import '../../features/shift_builder/data/datasources/shift_plan_local_data_source.dart';
import '../../features/shift_builder/data/datasources/shift_plan_remote_data_source.dart';
import '../../features/shift_builder/data/repositories/shift_plan_repository_impl.dart';
import '../../features/shift_builder/domain/repositories/shift_plan_repository.dart';
import '../../features/shift_builder/presentation/cubit/shift_builder_args.dart';
import '../../features/shift_builder/presentation/cubit/shift_builder_cubit.dart';
import '../../features/shift_builder/domain/entities/shift_plan.dart';
import '../../features/task_planner/data/datasources/task_local_data_source.dart';
import '../../features/task_planner/data/repositories/task_repository_impl.dart';
import '../../features/task_planner/domain/repositories/task_repository.dart';
import '../../features/task_planner/presentation/cubit/task_planner_cubit.dart';
import '../../features/sites/data/datasources/site_local_data_source.dart';
import '../../features/sites/data/datasources/site_remote_data_source.dart';
import '../../features/sites/data/repositories/place_search_repository_impl.dart';
import '../../features/sites/data/repositories/site_repository_impl.dart';
import '../../features/sites/domain/entities/site.dart';
import '../../features/sites/domain/repositories/place_search_repository.dart';
import '../../features/sites/domain/repositories/site_repository.dart';
import '../../features/sites/presentation/cubit/place_search_cubit.dart';
import '../../features/sites/presentation/cubit/site_cubit.dart';
import '../network/connectivity_cubit.dart';
import '../network/connectivity_service.dart';

final GetIt sl = GetIt.instance;

Future<void> configureDependencies(SharedPreferences preferences) async {
  await sl.reset();
  sl
    ..registerSingleton<SharedPreferences>(preferences)
    ..registerLazySingleton<AppDatabase>(() => AppDatabase())
    ..registerLazySingleton<ConnectivityService>(
      () => ConnectivityPlusService(Connectivity()),
    )
    ..registerLazySingleton<FirebaseAuth>(() => FirebaseAuth.instance)
    ..registerLazySingleton<FirebaseAuthDataSource>(
      () => FirebaseAuthDataSource(sl()),
    )
    ..registerLazySingleton<AuthRepository>(() => AuthRepositoryImpl(sl()))
    ..registerLazySingleton<FirebaseFirestore>(() {
      final firestore = FirebaseFirestore.instance;
      firestore.settings = const Settings(persistenceEnabled: false);
      return firestore;
    })
    ..registerLazySingleton<http.Client>(() => http.Client())
    ..registerLazySingleton<ForecastRemoteDataSource>(
      () => OpenMeteoForecastDataSource(sl()),
    )
    ..registerLazySingleton<ForecastLocalDataSource>(
      () => ForecastLocalDataSourceImpl(sl()),
    )
    ..registerLazySingleton<ForecastRepository>(
      () => ForecastRepositoryImpl(local: sl(), remote: sl()),
    )
    ..registerLazySingleton<PlaceSearchRepository>(
      () => PlaceSearchRepositoryImpl(sl()),
    )
    ..registerLazySingleton<ShiftPlanLocalDataSource>(
      () => ShiftPlanLocalDataSourceImpl(sl()),
    )
    ..registerLazySingleton<ShiftPlanRemoteDataSource>(
      () => FirestoreShiftPlanRemoteDataSource(sl()),
    )
    ..registerLazySingleton<ShiftPlanRepository>(
      () => ShiftPlanRepositoryImpl(local: sl(), remote: sl()),
    )
    ..registerLazySingleton<ActualConditionLocalDataSource>(
      () => ActualConditionLocalDataSourceImpl(sl()),
    )
    ..registerLazySingleton<ActualConditionRepository>(
      () => ActualConditionRepositoryImpl(local: sl()),
    )
    ..registerLazySingleton<ToleranceRepository>(
      () => ToleranceRepositoryImpl(sl()),
    )
    ..registerLazySingleton<AlertProfileLocalDataSource>(
      () => AlertProfileLocalDataSourceImpl(sl()),
    )
    ..registerLazySingleton<AlertProfileRemoteDataSource>(
      () => FirestoreAlertProfileRemoteDataSource(sl()),
    )
    ..registerLazySingleton<AlertProfileRepository>(
      () => AlertProfileRepositoryImpl(local: sl(), remote: sl()),
    )
    ..registerLazySingleton<TimeBlockLocalDataSource>(
      () => TimeBlockLocalDataSourceImpl(sl()),
    )
    ..registerLazySingleton<TimeBlockRepository>(
      () => TimeBlockRepositoryImpl(local: sl()),
    )
    ..registerLazySingleton<TaskLocalDataSource>(
      () => TaskLocalDataSourceImpl(sl()),
    )
    ..registerLazySingleton<TaskRepository>(
      () => TaskRepositoryImpl(local: sl()),
    )
    ..registerLazySingleton<SiteLocalDataSource>(
      () => SiteLocalDataSourceImpl(sl()),
    )
    ..registerLazySingleton<SiteRemoteDataSource>(
      () => FirestoreSiteRemoteDataSource(sl()),
    )
    ..registerLazySingleton<SiteRepository>(
      () => SiteRepositoryImpl(local: sl(), remote: sl()),
    )
    ..registerFactory<ConnectivityCubit>(() => ConnectivityCubit(sl()))
    ..registerFactory<AuthCubit>(() => AuthCubit(sl()))
    ..registerFactory<OnboardingCubit>(() => OnboardingCubit(sl()))
    ..registerFactory<PlaceSearchCubit>(() => PlaceSearchCubit(sl()))
    ..registerFactoryParam<ForecastCubit, Site, void>(
      (site, _) => ForecastCubit(
        repository: sl(),
        connectivity: sl(),
        site: site,
      ),
    )
    ..registerFactoryParam<ManualWeatherCubit, Site, void>(
      (site, _) => ManualWeatherCubit(repository: sl(), site: site),
    )
    ..registerFactoryParam<ShiftBuilderCubit, ShiftBuilderArgs, void>(
      (args, _) => ShiftBuilderCubit(
        plans: sl(),
        forecasts: sl(),
        tasks: sl(),
        args: args,
      ),
    )
    ..registerFactoryParam<BreakPlanCubit, BreakPlanArgs, void>(
      (args, _) => BreakPlanCubit(
        plans: sl(),
        tasks: sl(),
        profiles: sl(),
        forecasts: sl(),
        blocks: sl(),
        args: args,
      ),
    )
    ..registerLazySingleton<BriefPdfGenerator>(PdfBriefGenerator.new)
    ..registerLazySingleton<BriefOutput>(PrintingBriefOutput.new)
    ..registerFactoryParam<DailyBriefCubit, DailyBriefArgs, void>(
      (args, _) => DailyBriefCubit(
        tasks: sl(),
        blocks: sl(),
        profiles: sl(),
        forecasts: sl(),
        generator: sl(),
        output: sl(),
        args: args,
      ),
    )
    ..registerFactoryParam<ActualConditionsCubit, ActualConditionsArgs, void>(
      (args, _) => ActualConditionsCubit(
        readings: sl(),
        forecasts: sl(),
        tolerances: sl(),
        plans: sl(),
        args: args,
      ),
    )
    ..registerFactoryParam<TaskPlannerCubit, ShiftPlan, void>(
      (plan, _) => TaskPlannerCubit(repository: sl(), plan: plan),
    )
    ..registerFactoryParam<AlertSettingsCubit, String, void>(
      (userId, _) => AlertSettingsCubit(repository: sl(), userId: userId),
    )
    ..registerFactoryParam<SavedPlansCubit, String, void>(
      (userId, _) => SavedPlansCubit(
        repository: sl(),
        sites: sl(),
        profiles: sl(),
        connectivity: sl(),
        userId: userId,
      ),
    )
    ..registerFactoryParam<SiteCubit, String, void>(
      (userId, _) => SiteCubit(
        repository: sl(),
        connectivity: sl(),
        userId: userId,
      ),
    );
}
