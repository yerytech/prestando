import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prestando/data/repositories/business_repository_impl.dart';
import 'package:prestando/domain/repositories/business_repository.dart';

final profileServiceProvider =
    NotifierProvider<ProfileService, void>(ProfileService.new);

class ProfileService extends Notifier<void> {
  @override
  void build() {}

  Future<void> updateBusinessName(String name) async {
    try {
      if (name.isEmpty) return;
      final repository = BusinessRepositoryImpl();
      final result = await repository.getSettings();
      result.fold(
        (_) {},
        (settings) async {
          await repository.updateSettings(
            settings.copyWith(businessName: name),
          );
        },
      );
    } catch (_) {}
  }

  Future<void> updateSettings(BusinessSettings settings) async {
    try {
      final repository = BusinessRepositoryImpl();
      await repository.updateSettings(settings);
    } catch (_) {}
  }
}
