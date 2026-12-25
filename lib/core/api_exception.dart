/// An error the API returned, or a failure reaching it.
///
/// [code] is the API's stable machine code (`PLAN_LIMIT_REACHED`,
/// `PERMISSION_DENIED`, `NOT_A_MEMBER`, `DATE_UNAVAILABLE`, ...). The UI keys
/// its gating off it rather than off the human message.
class ApiException implements Exception {
  const ApiException({
    required this.code,
    required this.message,
    this.statusCode,
  });

  final String code;
  final String message;
  final int? statusCode;

  bool get isUnauthenticated => statusCode == 401 || code == 'UNAUTHENTICATED';
  bool get isPermissionDenied =>
      statusCode == 403 || code == 'PERMISSION_DENIED' || code == 'NOT_A_MEMBER';
  bool get isPlanLimit => statusCode == 402 || code == 'PLAN_LIMIT_REACHED';

  /// Network failures and timeouts get their own code so screens can offer a retry.
  static const String networkCode = 'NETWORK_ERROR';

  @override
  String toString() => 'ApiException($code, $message)';
}
