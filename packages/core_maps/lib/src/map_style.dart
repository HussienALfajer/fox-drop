/// The two looks of the customer app's map.
enum MapLook { day, night }

/// The style's address, set with `--dart-define=MAP_STYLE_URL=...`.
const _mapStyleUrl = String.fromEnvironment('MAP_STYLE_URL');

/// The style every map draws (architecture §7.2): [_mapStyleUrl], else
/// `/maps/style.json` on the API's own host (nginx on staging and
/// production), or, in a [debug] build against the development machine's
/// API (plain HTTP), on its port 8089 (compose.yaml's `maps` service).
///
/// With a [look], the customer app's own style by day or by night in place of
/// the one that the panel, the portal and the captain app draw.
String mapStyleUrl(String apiBaseUrl, {required bool debug, MapLook? look}) {
  final file = look == null ? 'style.json' : 'style-${look.name}.json';
  if (_mapStyleUrl.isNotEmpty) {
    return look == null
        ? _mapStyleUrl
        : Uri.parse(_mapStyleUrl).resolve(file).toString();
  }
  final api = Uri.parse(apiBaseUrl);
  final style = api.replace(path: '/maps/$file', query: null);
  final development = debug && api.scheme == 'http';
  return (development ? style.replace(port: 8089) : style).toString();
}
