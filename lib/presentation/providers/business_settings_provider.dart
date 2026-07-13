import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prestando/data/repositories/business_repository_impl.dart';
import 'package:prestando/domain/repositories/business_repository.dart';

final _businessRepository = BusinessRepositoryImpl();

final businessSettingsProvider = FutureProvider<BusinessSettings>((ref) async {
  final result = await _businessRepository.getSettings();
  return result.fold(
    (_) => const BusinessSettings(),
    (settings) => settings,
  );
});

final businessSettingsRepositoryProvider = Provider<BusinessRepositoryImpl>((ref) {
  return _businessRepository;
});
