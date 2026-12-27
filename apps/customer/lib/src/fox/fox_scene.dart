import 'fox_motion.dart';

/// What the fox shows, one drawing for each thing the customer is living
/// through. Its files are written by `scripts/fox-layers.mjs`.
enum FoxScene {
  /// Asking for the number, and while it is typed.
  numberAsk('number-ask', FoxMove.ready, held: 0, stands: {_Stand.beside}),

  /// The number is empty, short, too long, a landline or of an unknown code.
  numberShort(
    'number-short',
    FoxMove.wonder,
    held: 1320,
    stands: {_Stand.beside},
  ),

  /// The number is not on WhatsApp.
  numberNotOnWhatsapp(
    'number-not-on-whatsapp',
    FoxMove.shake,
    parts: [FoxPart.badge],
    held: 600,
    stands: {_Stand.beside},
  ),

  /// No answer from the server.
  offline(
    'offline',
    FoxMove.none,
    parts: [FoxPart.far, FoxPart.near, FoxPart.still],
    held: 1220,
  ),

  /// Too many codes or too many tries.
  codeAttemptsSpent('code-attempts-spent', FoxMove.bow, held: 0),

  /// The service that sends the codes is down, or our server failed.
  codeNotSent('code-not-sent', FoxMove.bow, held: 0),

  /// The server could not verify that this is the real app.
  appNotVerified(
    'app-not-verified',
    FoxMove.bow,
    held: 0,
    stands: {_Stand.beside},
  ),

  /// The code was sent, and while it is typed.
  codeSent(
    'code-sent',
    FoxMove.none,
    held: 900,
    stands: {_Stand.behindMessage},
  ),

  /// Another code can be asked for, and nothing is typed yet.
  codeNotArrived(
    'code-not-arrived',
    FoxMove.none,
    parts: [FoxPart.arrow],
    held: 900,
    stands: {_Stand.beside},
  ),

  /// The code is wrong.
  codeWrong(
    'code-wrong',
    FoxMove.shake,
    parts: [FoxPart.cross],
    held: 600,
    stands: {_Stand.beside, _Stand.behindMessage},
  ),

  /// The time of the code ran out.
  codeExpired('code-expired', FoxMove.bow, held: 0, stands: {_Stand.beside}),

  /// The number is verified.
  numberVerified(
    'number-verified',
    FoxMove.cheer,
    held: 1000,
    stands: {_Stand.beside},
  ),

  /// Asking for the customer's details, with their name on his board.
  detailsAsk('details-ask', FoxMove.ready, held: 0, stands: {_Stand.board}),

  /// A detail is missing or refused, or the save failed on our side.
  detailsMissing(
    'details-missing',
    FoxMove.shake,
    held: 600,
    stands: {_Stand.board},
  ),

  /// The home: asking where to deliver, the phone's place not to be had, a
  /// place outside every zone, and the vote for it.
  locate('locate', FoxMove.none, held: 0, blinks: false),
  locationOff('location-off', FoxMove.none, held: 0, blinks: false),
  outsideZone('outside-zone', FoxMove.none, held: 0, blinks: false),
  zoneVoted('zone-voted', FoxMove.none, held: 0, blinks: false, awaited: true),

  /// No restaurant delivers to the place.
  noRestaurants(
    'no-restaurants',
    FoxMove.none,
    held: 0,
    blinks: false,
    awaited: true,
  ),

  /// Orders are stopped for an emergency, and outside the platform's hours.
  emergencyStop('emergency-stop', FoxMove.none, held: 0, blinks: false),
  asleep('asleep', FoxMove.none, held: 0, blinks: false),

  /// The hour of the city.
  morning('morning', FoxMove.none, held: 0, blinks: false),
  noon('noon', FoxMove.none, held: 0, blinks: false),
  evening('evening', FoxMove.none, held: 0, blinks: false),
  night('night', FoxMove.none, held: 0, blinks: false),

  /// A guest where an account is needed.
  signIn('sign-in', FoxMove.none, held: 0, blinks: false),

  /// Nothing here: after filtering, among the notifications, among the orders.
  noResults('no-results', FoxMove.none, held: 0, blinks: false, awaited: true),
  noNotifications(
    'no-notifications',
    FoxMove.none,
    held: 0,
    blinks: false,
    awaited: true,
  ),
  noOrders('no-orders', FoxMove.none, held: 0, blinks: false, awaited: true);

  const FoxScene(
    this._file,
    this.arrival, {
    required this.held,
    this.parts = const [],
    this.blinks = true,
    this.awaited = false,
    Set<_Stand> stands = const {},
  }) : _stands = stands;

  final String _file;

  /// What he does once, the moment he is on stage.
  final FoxMove arrival;

  /// How long the things he holds move as he arrives, in milliseconds.
  final double held;
  final List<FoxPart> parts;

  /// Whether it has a drawing of the eyes shut (docs/brand/README.md).
  final bool blinks;

  /// Its picture is approved and its vector is not made yet (D.18b): nothing is
  /// shown. `AWAITED` in `scripts/fox-layers.mjs` says the same.
  final bool awaited;
  final Set<_Stand> _stands;

  String get drawing => 'assets/fox/$_file.svg';
  String get eyesShut => 'assets/fox/$_file-eyes-shut.svg';
  String layer(FoxPart part) => 'assets/fox/$_file-${part.name}.svg';

  /// Whether he holds a board, which shows a `FoxBoard`.
  bool get hasBoard => _stands.contains(_Stand.board);

  /// Whether he stands in the same place in both drawings, so one can take the
  /// place of the other without him leaving the stage.
  bool standsLike(FoxScene other) =>
      _stands.intersection(other._stands).isNotEmpty;
}

/// Something he holds that moves by itself, with the point it turns or grows
/// around, in the drawing's frame of 1024.
enum FoxPart {
  badge(821, 478),
  arrow(810.9, 389.5),
  cross(817.5, 414.5),

  /// The waves of the lost connection, which only fade; the one over his head
  /// stays, and is a part for its colour at night.
  far(528, 48.5),
  near(527.5, 93),
  still(527.5, 132);

  const FoxPart(this.x, this.y);

  final double x;
  final double y;
}

enum _Stand { beside, behindMessage, board }
