/// Bridges the workspace's persisted draft queue to the access host. This
/// object is owned by the host, not by a session-scoped provider.
final class WorkspaceAccessControls {
  WorkspaceAccessControls({
    required this.openAccount,
    required this.lock,
    required this.onMaintenanceFinished,
  });

  final Future<bool> Function() openAccount;
  final Future<bool> Function() lock;
  final void Function() onMaintenanceFinished;
  Future<bool> Function(bool automatic)? prepare;
  bool maintenanceBusy = false;
}
