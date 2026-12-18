import '../../calls/domain/call_log.dart';

/// A client, as `PersonResource` sends them.
///
/// Two lists are built from this, and they ask different questions. The call
/// queue is region-scoped; My Clients uses `?mine=1` — the clients this
/// telecaller is the assigned one of, wherever they sit. Both are scoped
/// server-side, so the app never sends a filter it could tamper with.
///
/// `last_call` is the last call **this** telecaller made on that person —
/// absent entirely if they never rang.
///
/// Carries every field the edit form reopens, not only the ones a list row
/// prints: My Clients is where editing starts, and the row it already has is
/// the form's initial value — there is no `GET /persons/{id}` to fetch one
/// back.
class Person {
  const Person({
    required this.id,
    required this.name,
    required this.type,
    required this.typeLabel,
    this.mobile,
    this.otherMobiles = const [],
    this.email,
    this.address,
    this.city,
    this.specialization,
    this.regionName,
    this.mrId,
    this.mrName,
    this.lastCall,
  });

  final int id;
  final String name;
  final String type;
  final String typeLabel;
  final String? mobile;

  /// Up to four numbers beside [mobile], the primary. Empty from a server
  /// that does not send them yet.
  final List<String> otherMobiles;

  /// Every number there is, the primary first.
  List<String> get numbers => [
    for (final number in [mobile ?? '', ...otherMobiles])
      if (number.trim().isNotEmpty) number,
  ];
  final String? email;
  final String? address;
  final String? city;
  final String? specialization;
  final String? regionName;

  /// The MR on the other side of this client — whoever added it. Null on a
  /// client an admin left one-sided; a client added from either app always
  /// has both. The id is what the edit form's dropdown reopens on.
  final int? mrId;
  final String? mrName;

  /// Shaped exactly as `/call-logs` returns a call, so one parser serves
  /// both — the server sends it through the Calls module's own resource.
  final CallLog? lastCall;

  bool get neverCalled => lastCall == null;

  bool get hasDueFollowUp => lastCall?.followUpDue ?? false;

  bool get canDial => numbers.isNotEmpty;

  String get subtitle => [
        typeLabel,
        if ((specialization ?? '').isNotEmpty) specialization,
        if ((city ?? '').isNotEmpty) city,
      ].join(' · ');

  factory Person.fromJson(Map<String, dynamic> json) {
    final call = (json['last_call'] as Map?)?.cast<String, dynamic>();

    return Person(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: json['name'] as String? ?? '',
      type: json['type'] as String? ?? '',
      typeLabel: json['type_label'] as String? ?? '',
      mobile: json['mobile'] as String?,
      otherMobiles: [
        ...?(json['other_mobiles'] as List?)?.whereType<String>(),
      ],
      email: json['email'] as String?,
      address: json['address'] as String?,
      city: json['city'] as String?,
      specialization: json['specialization'] as String?,
      regionName: (json['region'] as Map?)?['name'] as String?,
      mrId: ((json['assigned_mr'] as Map?)?['id'] as num?)?.toInt(),
      mrName: (json['assigned_mr'] as Map?)?['name'] as String?,
      lastCall: call == null ? null : CallLog.fromJson(call),
    );
  }
}
