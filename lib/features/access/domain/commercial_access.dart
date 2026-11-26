import 'access_policy.dart';

/// Explicit access context for commercial services. The legacy installation
/// mode is selected at composition, never as a repository default.
final class CommercialAccess {
  const CommercialAccess.unprotected()
    : _unprotected = true,
      _profile = null,
      _isCurrent = null;
  const CommercialAccess.locked()
    : _unprotected = false,
      _profile = null,
      _isCurrent = null;
  const CommercialAccess.session(
    OperatorProfile profile,
    bool Function() isCurrent,
  ) : _unprotected = false,
      _profile = profile,
      _isCurrent = isCurrent;

  final bool _unprotected;
  final OperatorProfile? _profile;
  final bool Function()? _isCurrent;

  AccessDecision decision(AccessAction action) {
    if (_unprotected) return AccessDecision.allowed;
    final profile = _profile;
    if (profile == null || !profile.active || _isCurrent?.call() != true) {
      return AccessDecision.denied;
    }
    return accessDecision(profile.role, action);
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
