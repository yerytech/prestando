import 'package:dartz/dartz.dart';
import '../../../core/errors/failures.dart';
import '../../entities/receipt.dart';
import '../../repositories/payment_repository.dart';

class GetAllReceipts {
  final PaymentRepository repository;

  GetAllReceipts(this.repository);

  Future<Either<Failure, List<Receipt>>> call() {
    return repository.getAllReceipts();
  }
}
