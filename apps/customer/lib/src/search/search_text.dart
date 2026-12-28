/// The rule of the search (CU §8.3), as the server has it
/// (`apps/server/src/modules/customers/search-text.ts`): no diacritics and no
/// tatweel, «ة» is «ه», «ى» is «ي», every alef is «ا», and Latin letters match
/// in any case.
library;

// Written by their numbers: the marks join what stands beside them.
final _marks = RegExp('[\u0610-\u061a\u064b-\u065f\u0670\u06d6-\u06ed\u0640]');
final _spaces = RegExp(r'\s+');

/// The form a search and the text searched are compared in.
///
/// The server first joins a letter and a mark written apart into one. Here the
/// mark alone is dropped, which ends in the same letter for every alef; «ؤ» and
/// «ئ» are put together first, as they stay letters of their own.
String searchText(String text) => text
    .replaceAll('\u0648\u0654', '\u0624')
    .replaceAll('\u064a\u0654', '\u0626')
    .replaceAll(_marks, '')
    .replaceAll(RegExp('[أإآٱ]'), 'ا')
    .replaceAll('ة', 'ه')
    .replaceAll('ى', 'ي')
    .toLowerCase()
    .replaceAll(_spaces, ' ')
    .trim();

/// Whether every word of [search] is part of one of [fields]; an empty search
/// matches nothing.
bool matchesSearch(String search, Iterable<String?> fields) {
  final words = searchText(search).split(' ').where((word) => word.isNotEmpty);
  if (words.isEmpty) return false;
  final text = fields.nonNulls.map(searchText).join(' ');
  return words.every(text.contains);
}
