import '../../../l10n/generated/app_localizations.dart';
import '../../services/szentiras_api_service.dart';

String szentirasApiErrorReason(
  AppLocalizations l10n,
  SzentirasApiException error,
) {
  switch (error.kind) {
    case SzentirasApiErrorKind.emptyKey:
      return l10n.szentirasErrorReasonEmptyKey;
    case SzentirasApiErrorKind.invalidKey:
      return l10n.szentirasErrorReasonInvalidKey;
    case SzentirasApiErrorKind.disabledKey:
      return l10n.szentirasErrorReasonDisabledKey;
    case SzentirasApiErrorKind.rateLimited:
      return l10n.szentirasErrorReasonRateLimited;
    case SzentirasApiErrorKind.httpError:
      final int? statusCode = error.statusCode;
      return statusCode != null
          ? l10n.szentirasErrorReasonHttpStatus(statusCode)
          : l10n.szentirasErrorReasonInvalidResponse;
    case SzentirasApiErrorKind.invalidResponse:
      return l10n.szentirasErrorReasonInvalidResponse;
    case SzentirasApiErrorKind.timeout:
      return l10n.szentirasErrorReasonTimeout;
    case SzentirasApiErrorKind.network:
      return l10n.szentirasErrorReasonNetwork;
  }
}

/// Inline verdict for the explicit "Test API key" button.
String szentirasApiKeyTestFailureMessage(AppLocalizations l10n, Object? error) {
  if (error is SzentirasApiException) {
    switch (error.kind) {
      case SzentirasApiErrorKind.emptyKey:
        return l10n.szentirasApiKeyTestEmpty;
      case SzentirasApiErrorKind.invalidKey:
        return l10n.szentirasApiKeyTestInvalid;
      case SzentirasApiErrorKind.disabledKey:
        return l10n.szentirasApiKeyTestDisabled;
      case SzentirasApiErrorKind.rateLimited:
      case SzentirasApiErrorKind.httpError:
      case SzentirasApiErrorKind.invalidResponse:
      case SzentirasApiErrorKind.timeout:
      case SzentirasApiErrorKind.network:
        return l10n.szentirasApiKeyTestFailed(
          szentirasApiErrorReason(l10n, error),
        );
    }
  }
  return l10n.szentirasApiKeyTestFailed(l10n.szentirasErrorReasonNetwork);
}
