class GlyphSets {
  static final List<String> uppercase =
  List.generate(26, (i) => String.fromCharCode(65 + i)); // A-Z
  static final List<String> lowercase =
  List.generate(26, (i) => String.fromCharCode(97 + i)); // a-z

  static const List<String> punctuation = [
    '.', ',', '!', '?', ':', ';',
    '\'', '"', '-', '–', '—',
    '(', ')', '[', ']', '{', '}',
    '/', '\\', '@', '#', '&', '%',
    '*', '+', '=', '<', '>',
  ];

  static List<String> all() => [
    ...uppercase,
    ...lowercase,
    ...punctuation,
  ];
}
