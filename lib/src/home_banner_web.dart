import 'package:web/web.dart' as web;

/// Drops one query parameter from the address bar without reloading the page.
void removeQueryParameter(String name) {
  final uri = Uri.parse(web.window.location.href);
  if (!uri.queryParameters.containsKey(name)) return;
  final rest = Map<String, List<String>>.of(uri.queryParametersAll)
    ..remove(name);
  final query = rest.isEmpty ? '' : '?${Uri(queryParameters: rest).query}';
  final fragment = uri.hasFragment ? '#${uri.fragment}' : '';
  web.window.history.replaceState(
    web.window.history.state,
    '',
    '${uri.path}$query$fragment',
  );
}

/// Leaves the app for [url] on the same site.
void open(String url) => web.window.location.assign(url);
