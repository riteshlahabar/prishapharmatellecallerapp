import 'call_product_line.dart';
import 'call_status.dart';

/// A logged call, as `CallLogResource` sends it.
///
/// `follow_up_open` and `follow_up_due` are computed server-side, so the
/// queue badge never trusts the device clock (docs/api/v1-telecaller.md).
class CallLog {
  const CallLog({
    required this.id,
    required this.statusLabel,
    this.status,
    this.notes,
    this.calledAt,
    this.followUpAt,
    this.followUpDoneAt,
    this.followUpOpen = false,
    this.followUpDue = false,
    this.personId,
    this.personName,
    this.personMobile,
    this.personOtherMobiles = const [],
    this.personCity,
    this.products = const [],
  });

  final int id;
  final CallStatus? status;
  final String statusLabel;
  final String? notes;
  final DateTime? calledAt;
  final DateTime? followUpAt;
  final DateTime? followUpDoneAt;

  /// A call-back was promised and has not been closed.
  final bool followUpOpen;

  /// Promised, still open, and the time has come.
  final bool followUpDue;

  final int? personId;
  final String? personName;
  final String? personMobile;

  /// Up to four numbers beside [personMobile], the main one. Empty from a
  /// server that does not send them yet.
  final List<String> personOtherMobiles;
  final String? personCity;

  /// What was discussed, priced as it was when the call was logged.
  ///
  /// Empty on a call with nothing to record — the normal case — but also on a
  /// row from an endpoint that did not load the lines. `/call-logs` does load
  /// them, which is why the history card and its detail screen may show them;
  /// do not read an empty list as "none were entered" anywhere else.
  final List<CallProductLine> products;

  factory CallLog.fromJson(Map<String, dynamic> json) {
    final person = (json['person'] as Map?)?.cast<String, dynamic>();

    return CallLog(
      id: (json['id'] as num?)?.toInt() ?? 0,
      status: CallStatus.fromValue(json['status'] as String?),
      statusLabel: json['status_label'] as String? ?? '',
      notes: json['notes'] as String?,
      calledAt: DateTime.tryParse(json['called_at'] as String? ?? ''),
      followUpAt: DateTime.tryParse(json['follow_up_at'] as String? ?? ''),
      followUpDoneAt: DateTime.tryParse(
        json['follow_up_done_at'] as String? ?? '',
      ),
      followUpOpen: json['follow_up_open'] == true,
      followUpDue: json['follow_up_due'] == true,
      personId: (person?['id'] as num?)?.toInt(),
      personName: person?['name'] as String?,
      personMobile: person?['mobile'] as String?,
      personOtherMobiles: [
        ...?(person?['other_mobiles'] as List?)?.whereType<String>(),
      ],
      personCity: person?['city'] as String?,
      products: [
        for (final line in (json['products'] as List? ?? const []))
          if (line is Map)
            CallProductLine.fromJson(line.cast<String, dynamic>()),
      ],
    );
  }

  /// Every number the client has, the main one first.
  List<String> get personNumbers => [
    for (final number in [personMobile ?? '', ...personOtherMobiles])
      if (number.trim().isNotEmpty) number,
  ];

  /// What the lines came to, added up here rather than taken from a total the
  /// server does not send.
  double get productsTotal =>
      products.fold(0, (sum, line) => sum + line.lineTotal);

  String get productsTotalLabel => '₹${productsTotal.toStringAsFixed(2)}';
}
