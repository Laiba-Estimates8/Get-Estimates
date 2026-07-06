import 'dart:async';

import 'package:app/features/auth/data/models/fabricator_verification_draft_model.dart';
import 'package:hive_flutter/hive_flutter.dart';

class FabricatorVerificationDraftLocalDataSource {
  static const String _boxName = 'fabricator_verification_draft_box';
  static const String _draftKey = 'current_draft';

  Future<Box<dynamic>> _openBox() async {
    if (Hive.isBoxOpen(_boxName)) {
      return Hive.box<dynamic>(_boxName);
    }
    return Hive.openBox<dynamic>(_boxName);
  }

  Future<FabricatorVerificationDraftModel?> loadDraft() async {
    final box = await _openBox();
    final raw = box.get(_draftKey);
    if (raw is! Map) {
      return null;
    }
    return FabricatorVerificationDraftModel.fromJson(
      Map<String, dynamic>.from(raw),
    );
  }

  Future<void> saveDraft(FabricatorVerificationDraftModel draft) async {
    final box = await _openBox();
    await box.put(_draftKey, draft.toJson());
  }

  Future<void> clearDraft() async {
    final box = await _openBox();
    await box.delete(_draftKey);
  }
}
