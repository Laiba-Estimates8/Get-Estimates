import 'dart:async';

import 'package:app/core/errors/failures.dart';
import 'package:app/core/result/result.dart';
import 'package:app/features/subscription/data/datasources/fabricator_subscription_local_data_source.dart';
import 'package:app/features/subscription/data/datasources/fabricator_subscription_remote_data_source.dart';
import 'package:app/features/subscription/domain/entities/fabricator_subscription_view_data.dart';
import 'package:app/features/subscription/domain/repositories/fabricator_subscription_repository.dart';
import 'package:firebase_core/firebase_core.dart';

class FabricatorSubscriptionRepositoryImpl
    implements FabricatorSubscriptionRepository {
  FabricatorSubscriptionRepositoryImpl(this._remote, this._local);

  final FabricatorSubscriptionRemoteDataSource _remote;
  final FabricatorSubscriptionLocalDataSource _local;

  @override
  Stream<Result<FabricatorSubscriptionViewData>> watchViewData() async* {
    final uid = _remote.currentUserId;
    if (uid.isEmpty) {
      yield const ResultFailure<FabricatorSubscriptionViewData>(
        AuthFailure('Sign in again to continue.'),
      );
      return;
    }

    final cached = await _local.load(uid);
    if (cached != null) {
      yield Success<FabricatorSubscriptionViewData>(cached);
    }

    yield* _remote
        .watchViewData()
        .asyncMap((viewData) async {
          final fresh = viewData.copyWith(isLocalCache: false);
          await _local.save(fresh);
          return Success<FabricatorSubscriptionViewData>(fresh);
        })
        .handleError((_) {})
        .asyncExpand((result) async* {
          yield result;
        })
        .transform(_errorMapper());
  }

  StreamTransformer<
    Success<FabricatorSubscriptionViewData>,
    Result<FabricatorSubscriptionViewData>
  >
  _errorMapper() {
    return StreamTransformer.fromHandlers(
      handleData: (data, sink) => sink.add(data),
      handleError: (error, stackTrace, sink) {
        sink.add(
          ResultFailure<FabricatorSubscriptionViewData>(_mapFailure(error)),
        );
      },
    );
  }

  @override
  Future<Result<void>> ensureSubscriptionRecord() async {
    try {
      await _remote.ensureSubscriptionRecord();
      return const Success<void>(null);
    } catch (error) {
      return ResultFailure<void>(_mapFailure(error));
    }
  }

  @override
  Future<Result<void>> submitPaymentProof({
    required String planId,
    required String planLabel,
    required String planInterval,
    required int amountPkr,
    required String payerName,
    required String localImagePath,
  }) async {
    try {
      await _remote.submitPaymentProof(
        planId: planId,
        planLabel: planLabel,
        planInterval: planInterval,
        amountPkr: amountPkr,
        payerName: payerName,
        localImagePath: localImagePath,
      );
      return const Success<void>(null);
    } catch (error) {
      return ResultFailure<void>(_mapFailure(error));
    }
  }

  @override
  Future<Result<void>> updateCancelAtPeriodEnd(bool enabled) async {
    try {
      await _remote.updateCancelAtPeriodEnd(enabled);
      return const Success<void>(null);
    } catch (error) {
      return ResultFailure<void>(_mapFailure(error));
    }
  }

  Failure _mapFailure(Object error) {
    if (error is FirebaseException) {
      final message = error.message?.trim();
      if (error.code == 'permission-denied' || error.code == 'unauthorized') {
        return PermissionFailure(
          message?.isNotEmpty == true
              ? message!
              : 'You do not have permission to complete this action.',
        );
      }
      if (error.code == 'network-request-failed') {
        return NetworkFailure(
          message?.isNotEmpty == true
              ? message!
              : 'Network connection failed. Try again.',
        );
      }
      return PersistenceFailure(
        message?.isNotEmpty == true ? message! : error.toString(),
      );
    }
    if (error is StateError) {
      return ValidationFailure(error.message);
    }
    return UnknownFailure(error.toString());
  }
}
