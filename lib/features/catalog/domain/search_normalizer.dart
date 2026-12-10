/// Normalizes search text so Arabic letter variants match each
/// other: `ايفون`, `أيفون` and `آيفون` all find the same product,
/// and `ى`/`ي`, `ة`/`ه`, `ؤ`/`و`, `ئ`/`ي` are interchangeable.
/// Diacritics and tatweel are dropped, Arabic-Indic digits become
/// Western digits, and Latin text is lowercased.
///
/// This mirrors `public.normalize_search_text` in the database
/// (migration `20261210180001_search_normalization.sql`), which
/// fills the generated `name_ar_search` / `name_en_search`
/// columns the catalog searches. Keep the two in step: the query
/// term and the stored names must normalize identically.
String normalizeSearchText(String input) {
  final buffer = StringBuffer();
  for (final rune in input.toLowerCase().runes) {
    final mapped = _letterVariants[rune];
    if (mapped != null) {
      buffer.writeCharCode(mapped);
    } else if (!_isDropped(rune)) {
      buffer.writeCharCode(rune);
    }
  }
  return buffer.toString();
}

const Map<int, int> _letterVariants = {
  0x0623: 0x0627, // أ -> ا
  0x0625: 0x0627, // إ -> ا
  0x0622: 0x0627, // آ -> ا
  0x0671: 0x0627, // ٱ -> ا
  0x0649: 0x064A, // ى -> ي
  0x0629: 0x0647, // ة -> ه
  0x0624: 0x0648, // ؤ -> و
  0x0626: 0x064A, // ئ -> ي
  // Arabic-Indic and Eastern Arabic digits -> Western digits.
  0x0660: 0x30, 0x0661: 0x31, 0x0662: 0x32, 0x0663: 0x33, 0x0664: 0x34,
  0x0665: 0x35, 0x0666: 0x36, 0x0667: 0x37, 0x0668: 0x38, 0x0669: 0x39,
  0x06F0: 0x30, 0x06F1: 0x31, 0x06F2: 0x32, 0x06F3: 0x33, 0x06F4: 0x34,
  0x06F5: 0x35, 0x06F6: 0x36, 0x06F7: 0x37, 0x06F8: 0x38, 0x06F9: 0x39,
};

/// Tatweel and Arabic diacritics carry no search meaning.
bool _isDropped(int rune) =>
    rune == 0x0640 || // tatweel
    (rune >= 0x064B && rune <= 0x065F) || // tanwin, harakat, shadda...
    rune == 0x0670; // superscript alef
