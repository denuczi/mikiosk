import 'dart:convert';

import 'access_policy.dart';

/// Explicit access context for commercial services. The legacy installation
/// mode is selected at composition, never as a repository default.
final class CommercialAccess {
  const CommercialAccess.unprotected()
    : _unprotected = true,
      _profile = null,
      _isCurrent = null,
      _verifyOwner = null;
  const CommercialAccess.unprotectedSession(bool Function() isCurrent)
    : _unprotected = true,
      _profile = null,
      _isCurrent = isCurrent,
      _verifyOwner = null;
  const CommercialAccess.locked()
    : _unprotected = false,
      _profile = null,
      _isCurrent = null,
      _verifyOwner = null;
  const CommercialAccess.session(
    OperatorProfile profile,
    bool Function() isCurrent, {
    this._verifyOwner,
  }) : _unprotected = false,
       _profile = profile,
       _isCurrent = isCurrent;

  final bool _unprotected;
  final OperatorProfile? _profile;
  final bool Function()? _isCurrent;
  final Future<OperatorProfile> Function(String)? _verifyOwner;

  AccessDecision decision(AccessAction action) {
    if (_unprotected) {
      return _isCurrent == null || _isCurrent.call()
          ? AccessDecision.allowed
          : AccessDecision.denied;
    }
    final profile = _profile;
    if (profile == null || !profile.active || _isCurrent?.call() != true) {
      return AccessDecision.denied;
    }
    return accessDecision(profile.role, action);
  }

  OperatorProfile? get actor {
    final profile = _profile;
    return profile != null && profile.active && _isCurrent?.call() == true
        ? profile
        : null;
  }

  /// Capture provenance at the last admission check before a write.
  /// The caller must already have authorized the exact action (and grant,
  /// when required). A revoked scope must never look like a legacy installation.
  OperatorProfile? captureActor(AccessAction action) {
    final result = decision(action);
    if (result == AccessDecision.denied) {
      throw CommercialAccessDenied(action, result);
    }
    return _profile;
  }

  bool canRequest(AccessAction action) =>
      decision(action) == AccessDecision.ownerApproval;

  /// The verifier is injected by the trusted session controller. This is an
  /// in-process capability, not a boundary against modified application code.
  Future<OperationApproval> approve(
    ApprovalRequest request,
    String password,
  ) async {
    final verify = _verifyOwner;
    if (!canRequest(request.action) || verify == null) {
      throw CommercialAccessDenied(request.action, decision(request.action));
    }
    final owner = await verify(password);
    if (!owner.active ||
        owner.role != OperatorRole.owner ||
        !canRequest(request.action)) {
      throw CommercialAccessDenied(request.action, AccessDecision.denied);
    }
    return OperationApproval._(this, request, owner);
  }

  /// Call at the final write boundary, after checking the current resource.
  /// A failed write intentionally burns the grant; retry requires approval.
  OperatorProfile? authorize(
    ApprovalRequest request,
    OperationApproval? grant,
  ) {
    if (allows(request.action)) {
      return null;
    }
    if (!canRequest(request.action) ||
        grant == null ||
        !identical(grant._scope, this) ||
        grant._used ||
        grant._age.elapsed >= const Duration(minutes: 2) ||
        grant._request.action != request.action ||
        grant._request.payload != request.payload) {
      throw CommercialAccessDenied(request.action, decision(request.action));
    }
    grant._used = true;
    return grant.owner;
  }

  bool allows(AccessAction action) =>
      decision(action) == AccessDecision.allowed;

  void require(AccessAction action) {
    final result = decision(action);
    if (result != AccessDecision.allowed) {
      throw CommercialAccessDenied(action, result);
    }
  }
}

final class CommercialAccessDenied implements Exception {
  const CommercialAccessDenied(this.action, this.decision);

  final AccessAction action;
  final AccessDecision decision;
}

/// Canonical positional data from trusted domain request builders.
final class ApprovalRequest {
  ApprovalRequest(this.action, List<Object?> fields)
    : payload = jsonEncode(fields);
  final AccessAction action;
  final String payload;
}

final class OperationApproval {
  OperationApproval._(this._scope, this._request, this.owner);
  final CommercialAccess _scope;
  final ApprovalRequest _request;
  final OperatorProfile owner;
  final Stopwatch _age = Stopwatch()..start();
  bool _used = false;
}

typedef OwnerApprovalPrompt = Future<OperationApproval?> Function(
  ApprovalRequest request,
  String summary,
);
