import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'data/layout_plan_local_source.dart';
import 'data/layout_plan_remote_source.dart';
import 'data/layout_plan_repository_impl.dart';
import 'presentation/bloc/layout_plan_cubit.dart';
import 'presentation/pages/layout_plans_page.dart';

/// Composition boundary; presentation only talks to the Cubit/use cases.
class LayoutPlansFeature extends StatelessWidget {
  const LayoutPlansFeature({super.key, this.claimGuestDraft = false});
  final bool claimGuestDraft;
  static final _local = LayoutPlanLocalSource();
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => LayoutPlanCubit(
      LayoutPlanRepositoryImpl(local: _local, remote: LayoutPlanRemoteSource()),
    )..initialize(claimGuestDraft: claimGuestDraft),
    child: const LayoutPlansPage(),
  );
}
