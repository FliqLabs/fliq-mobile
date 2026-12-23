import 'package:equatable/equatable.dart';

import '../../../../core/format/fliq_handle.dart';

/// A payment request link. The shared link is `https://fliq.cash/pay/{name}/{code}`, and the web page's
/// "Open fliq" button opens `fliq://pay/{name}/{code}`.
final class PayLink extends Equatable {
  const PayLink({required this.name, required this.code});

  static final _part = RegExp(r'^[A-Za-z0-9._-]{1,64}$');

  final String name;
  final String code;

  /// Where the app opens it.
  String get location => '/pay/$name/$code';

  /// Reads a link from outside, or the app's own `/pay/{name}/{code}` location. Anything else is null.
  static PayLink? parse(Uri uri) {
    var parts = uri.pathSegments.where((part) => part.isNotEmpty).toList();
    final scheme = uri.scheme.toLowerCase();
    final host = uri.host.toLowerCase();
    switch (scheme) {
      case 'fliq':
        if (host != 'pay') return null;
      case 'https' || 'http' || '':
        if (scheme.isNotEmpty && host != 'fliq.cash' && host != 'www.fliq.cash' && host != 'pay.fliq.money') {
          return null;
        }
        if (host != 'pay.fliq.money') {
          if (parts.isEmpty || parts.first.toLowerCase() != 'pay') return null;
          parts = parts.sublist(1);
        }
      default:
        return null;
    }
    if (parts.length != 2 || !_part.hasMatch(parts[0]) || !_part.hasMatch(parts[1])) return null;
    return PayLink(name: parts[0].toLowerCase(), code: parts[1]);
  }

  @override
  List<Object?> get props => [name, code];
}

/// `GET /pay/{name}/{code}`: the request as the payer sees it.
final class PublicRequest extends Equatable {
  const PublicRequest({
    required this.nearAccount,
    required this.amount,
    required this.note,
    required this.state,
    this.displayName,
    this.photoUrl,
  });

  final String nearAccount;
  final String? displayName;
  final String? photoUrl;

  /// US dollars, as the API's decimal text.
  final String amount;
  final String note;

  /// open, paid or cancelled.
  final String state;

  /// Why it can't be paid from this account, or null when it can. [me] is the signed-in fliq account.
  String? problem({String? me}) {
    if (state == 'paid') return 'This request has already been paid.';
    if (state != 'open') return 'This request was cancelled.';
    if (me != null && FliqHandle.of(me) == FliqHandle.of(nearAccount)) {
      return 'This is your own request. Send the link to the person paying you.';
    }
    return null;
  }

  @override
  List<Object?> get props => [nearAccount, displayName, photoUrl, amount, note, state];
}
