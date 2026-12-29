import '../../../shared/enums.dart';
import '../domain/quick_expense.dart';
import '../domain/suggestions.dart';
import '../text/normalize_vietnamese.dart';

/// Pure-Dart, offline, deterministic Vietnamese natural quick-expense parser.
///
/// Outputs a [QuickExpenseParseResult] with calibrated confidence and explicit
/// ambiguity flags so `QuickSplitScreen` can pre-fill fields without guessing
/// missing or conflicting financial data.
class VietnameseQuickExpenseParser implements QuickExpenseParser {
  final CategoryClassifier? categoryClassifier;

  const VietnameseQuickExpenseParser({this.categoryClassifier});

  static final BigInt _maxSafeVndBig = BigInt.from(9007199254740991);
  static const int _maxInputLength = 500;

  // ---------------------------------------------------------------------------
  // Pre-compiled regular expressions (compiled once at startup, no nested loops)
  // ---------------------------------------------------------------------------

  static final RegExp _dateSlashRegex = RegExp(
    r'(?<![\d.,])\b(\d{1,2})[/-](\d{1,2})(?:[/-](\d{2,4}))?\b(?![\d.,])',
  );
  static final RegExp _isoDateRegex = RegExp(
    r'\b\d{4}-\d{1,2}-\d{1,2}\b',
  );
  static final RegExp _dateWordRegex = RegExp(
    r'\b(?:ngay|thang|nam)\s+\d{1,4}\b',
  );
  static final RegExp _timeColonRegex = RegExp(
    r'\b\d{1,2}:\d{2}(?::\d{2})?\b',
  );
  static final RegExp _timeHourRegex = RegExp(
    r'\b\d{1,2}h(?:\d{1,2})?\b',
  );
  static final RegExp _phoneRegex = RegExp(
    r'\b0\d{8,10}\b',
  );
  static final RegExp _percentRegex = RegExp(
    r'(?<!\d)-?\d+(?:[.,]\d+)?\s*%',
  );
  static final RegExp _ratioRegex = RegExp(
    r'\b\d{1,3}\s*/\s*\d{1,3}\b',
  );
  static final RegExp _splitRatioContextRegex = RegExp(
    r'\b(?:chia|ty le|ti le)\b',
  );

  // Per-unit pricing: "2 ly tra sua 35k/ly"
  static final RegExp _perUnitRegex = RegExp(
    r'\b(-?\d+)\s+(ly|coc|to|bat|dia|phan|suat|chai|lon|cai|chiec|ve|goi|hop|qua|trai|mieng|o|bo|cap|doi)\b([^₫,;+\n]{0,40}?)\b(\d+(?:[.,]\d+)?)\s*(ty|trieu|tr|cu|nghin|ngan|ng|k|vnd|₫)?\s*/\s*\2\b',
  );

  // Validate the whole numeric token before a permissive pattern can
  // salvage a suffix (e.g. 12..5k -> 5k).
  static final RegExp _separatedNumber = RegExp(
    r'\b(\d+(?:[.,]+\d+)+)\s*(ty|trieu|tr|cu|nghin|ngan|ng|k|vnd|d|₫)?',
  );
  static final RegExp _validGrouping =
      RegExp(r'^\d{1,3}([.,])\d{3}(?:\1\d{3})*$');
  static final RegExp _singleDecimal = RegExp(r'^\d+[.,]\d+$');
  // Check only leftovers after valid units and compact forms were consumed.
  static final RegExp _badSuffix = RegExp(
    r'\b\d+(?!kg\b|km\b|kwh\b)(?:k|tr)(?:[a-z]+|\d{4,})\b',
  );

  // Explicit negative or zero money expressions (must be detected before positive)
  static final RegExp _negativeMoneyRegex = RegExp(
    r'(?:^|[\s(,;+:=])-\s*\d+(?:[.,]\d+)*(?:\s*(?:ty|trieu|tr|cu|nghin|ngan|ng|k|vnd|₫))?(?=$|\s|[,;)+=!?.])',
  );
  static final RegExp _zeroMoneyRegex = RegExp(
    r'(?<![\d.,])\b0+(?:[.,]0+)?\s*(?:ty|trieu|tr|cu|nghin|ngan|ng|k|vnd|₫)(?=$|\s|[,;.!?)+])',
  );

  // Explicit multiplier attached to money
  static final RegExp _postfixMultRegex = RegExp(
    r'^\s*(?:\*|×|x(?=\s*-?\d))\s*(-?\d+)\b',
  );
  static final RegExp _prefixMultRegex = RegExp(
    r'(?:^|[\s(,;+])(?:(-?\d+)\s*(?:\*|×|x)|(?:\*|×|x)\s*(-?\d+))\s*$',
  );

  // Ordered money candidate patterns on masked folded text
  static final RegExp _ruoiMoneyRegex = RegExp(
    r'\b(\d+)\s*(ty|trieu|tr|cu|nghin|ngan|k)\s+ruoi\b',
  );
  static final RegExp _compactMoneyRegex = RegExp(
    r'\b(\d+)\s*(tr|trieu|cu|k)\s*(\d{1,3})\b',
  );
  static final RegExp _groupedScaledMoneyRegex = RegExp(
    r'\b(\d{1,3}(?:[.,]\d{3})+)\s*(ty|trieu|tr|cu|nghin|ngan|ng|k)\b',
  );
  static final RegExp _decimalScaledMoneyRegex = RegExp(
    r'\b(\d+[.,]\d+)\s*(ty|trieu|tr|cu|nghin|ngan|ng|k)\b',
  );
  static final RegExp _intScaledMoneyRegex = RegExp(
    r'\b(\d+)\s*(ty|trieu|tr|cu|nghin|ngan|ng|k)(?:\s*(?:vnd|₫))?(?=$|\s|[,;.!?)+\-])',
  );
  static final RegExp _groupedVndMoneyRegex = RegExp(
    r'\b(\d{1,3}(?:[.,]\d{3})+)(?:\s*(?:vnd|₫|d(?=$|\s|[,;.!?)])))?(?=$|\s|[,;.!?)+\-])',
  );
  static final RegExp _explicitVndRegex = RegExp(
    r'\b(\d+)\s*(?:vnd|₫|d)(?=$|\s|[,;.!?)+\-])',
  );
  static final RegExp _bareLargeIntRegex = RegExp(
    r'\b(\d{4,})\b',
  );
  static final RegExp _afterCompactStopNounRegex = RegExp(
    r'^\s*(?:nguoi|ly|coc|to|bat|phan|suat|cai|mon|chai|lon|ve|%)\b',
  );

  static final RegExp _multiItemSplitRegex = RegExp(r'\s*(?:\+|,|;|\bva\b)\s*');
  static final RegExp _customCueRegex = RegExp(
    r'\b(?:chia rieng|chia khong deu|chia ko deu|chia theo mon|chia theo ty le|chia theo ti le|chia ty le|chia ti le|chia %|theo ty le|theo ti le)\b',
  );
  static final RegExp _splitCueRegex = RegExp(
    r'\b(?:chia doi|chia deu|chia chung|chia cho|chia|share)\b',
  );
  static final RegExp _groupCueRegex = RegExp(
    r'\b(?:nhom|group|team|phong|lop|clb)\b',
  );
  // Repayments, negated transactions and transfers are not new debts.
  static final RegExp _unsupportedIntent = RegExp(
    r'\b(?:(?:khong|ko|chua|chang|dung)(?: con| co| phai| he| muon)? (?:no|vay|muon|tra|ung|cho vay|chia|thanh toan)|'
    r'(?:da|vua) (?:tra|thanh toan)|tra (?:lai|het|xong|gop|roi)|'
    r'tra(?: \w+){0,4} no|(?:xoa|doi|thu|giam|tru|het|thanh toan) no|hoan (?:tien|tra)|'
    r'chuyen (?:khoan|tien)|tat toan)\b',
  );
  static final _teaKey = _analyzeCanonicalToken('trà').canonicalKey;
  static final _wantKey = _analyzeCanonicalToken('muốn').canonicalKey;
  static final RegExp _splitCount = RegExp(
    r'\bchia (doi|hai|ba|bon|tu|nam|sau|bay|tam|chin|muoi|\d+)(?!\s*[%/])(?=$|[\s,;.!?])',
  );
  static const _countWords = {
    'doi': 2,
    'hai': 2,
    'ba': 3,
    'bon': 4,
    'tu': 4,
    'nam': 5,
    'sau': 6,
    'bay': 7,
    'tam': 8,
    'chin': 9,
    'muoi': 10,
  };
  static final RegExp _lendVerbRegex = RegExp(
    r'\b(?:muon|vay|no)\b',
  );
  static final RegExp _payForVerbRegex = RegExp(
    r'^(?:tra ho|tra gium|tra dum|mua ho|mua gium|mua dum|ung cho|ung ho|ung gium|ung|dong ho|dong gium|thanh toan ho|tra tien ho|tra tien gium)$',
  );

  // ---------------------------------------------------------------------------
  // Canonical Unicode character decomposition & Vietnamese folding tables
  // ---------------------------------------------------------------------------

  static const Map<String, ({String base, List<int> marks})> _nfcDecomp = {
    'à': (base: 'a', marks: [0x0300]),
    'á': (base: 'a', marks: [0x0301]),
    'ả': (base: 'a', marks: [0x0309]),
    'ã': (base: 'a', marks: [0x0303]),
    'ạ': (base: 'a', marks: [0x0323]),
    'ă': (base: 'a', marks: [0x0306]),
    'ằ': (base: 'a', marks: [0x0300, 0x0306]),
    'ắ': (base: 'a', marks: [0x0301, 0x0306]),
    'ẳ': (base: 'a', marks: [0x0306, 0x0309]),
    'ẵ': (base: 'a', marks: [0x0303, 0x0306]),
    'ặ': (base: 'a', marks: [0x0306, 0x0323]),
    'â': (base: 'a', marks: [0x0302]),
    'ầ': (base: 'a', marks: [0x0300, 0x0302]),
    'ấ': (base: 'a', marks: [0x0301, 0x0302]),
    'ẩ': (base: 'a', marks: [0x0302, 0x0309]),
    'ẫ': (base: 'a', marks: [0x0302, 0x0303]),
    'ậ': (base: 'a', marks: [0x0302, 0x0323]),
    'đ': (base: 'đ', marks: []),
    'è': (base: 'e', marks: [0x0300]),
    'é': (base: 'e', marks: [0x0301]),
    'ẻ': (base: 'e', marks: [0x0309]),
    'ẽ': (base: 'e', marks: [0x0303]),
    'ẹ': (base: 'e', marks: [0x0323]),
    'ê': (base: 'e', marks: [0x0302]),
    'ề': (base: 'e', marks: [0x0300, 0x0302]),
    'ế': (base: 'e', marks: [0x0301, 0x0302]),
    'ể': (base: 'e', marks: [0x0302, 0x0309]),
    'ễ': (base: 'e', marks: [0x0302, 0x0303]),
    'ệ': (base: 'e', marks: [0x0302, 0x0323]),
    'ì': (base: 'i', marks: [0x0300]),
    'í': (base: 'i', marks: [0x0301]),
    'ỉ': (base: 'i', marks: [0x0309]),
    'ĩ': (base: 'i', marks: [0x0303]),
    'ị': (base: 'i', marks: [0x0323]),
    'ò': (base: 'o', marks: [0x0300]),
    'ó': (base: 'o', marks: [0x0301]),
    'ỏ': (base: 'o', marks: [0x0309]),
    'õ': (base: 'o', marks: [0x0303]),
    'ọ': (base: 'o', marks: [0x0323]),
    'ô': (base: 'o', marks: [0x0302]),
    'ồ': (base: 'o', marks: [0x0300, 0x0302]),
    'ố': (base: 'o', marks: [0x0301, 0x0302]),
    'ổ': (base: 'o', marks: [0x0302, 0x0309]),
    'ỗ': (base: 'o', marks: [0x0302, 0x0303]),
    'ộ': (base: 'o', marks: [0x0302, 0x0323]),
    'ơ': (base: 'o', marks: [0x031B]),
    'ờ': (base: 'o', marks: [0x0300, 0x031B]),
    'ớ': (base: 'o', marks: [0x0301, 0x031B]),
    'ở': (base: 'o', marks: [0x0309, 0x031B]),
    'ỡ': (base: 'o', marks: [0x0303, 0x031B]),
    'ợ': (base: 'o', marks: [0x031B, 0x0323]),
    'ù': (base: 'u', marks: [0x0300]),
    'ú': (base: 'u', marks: [0x0301]),
    'ủ': (base: 'u', marks: [0x0309]),
    'ũ': (base: 'u', marks: [0x0303]),
    'ụ': (base: 'u', marks: [0x0323]),
    'ư': (base: 'u', marks: [0x031B]),
    'ừ': (base: 'u', marks: [0x0300, 0x031B]),
    'ứ': (base: 'u', marks: [0x0301, 0x031B]),
    'ử': (base: 'u', marks: [0x0309, 0x031B]),
    'ữ': (base: 'u', marks: [0x0303, 0x031B]),
    'ự': (base: 'u', marks: [0x031B, 0x0323]),
    'ỳ': (base: 'y', marks: [0x0300]),
    'ý': (base: 'y', marks: [0x0301]),
    'ỷ': (base: 'y', marks: [0x0309]),
    'ỹ': (base: 'y', marks: [0x0303]),
    'ỵ': (base: 'y', marks: [0x0323]),
  };

  static const Set<String> _selfPronouns = {
    'toi',
    'minh',
    'tao',
    'to',
  };

  static const Set<String> _honorifics = {
    'anh',
    'chi',
    'em',
    'ban',
    'ong',
    'ba',
    'co',
    'chu',
  };

  static const Set<String> _fillerWords = {
    'phi',
    'khoan',
    'cho',
    'voi',
    'cung',
    'cua',
    'ho',
    'gium',
    'dum',
    'nha',
    'nhe',
    'moi',
    'vua',
    'hom',
    'nay',
    'qua',
    'luc',
    'vao',
    'va',
    'tai',
    'o',
    'tu',
    've',
    'ra',
    'len',
    'xuong',
    'het',
    'tat',
    'ca',
    'nhau',
    'share',
    'chia',
    'doi',
    'deu',
    'chung',
    'rieng',
    'khong',
    'ko',
    'nhom',
    'group',
    'team',
    'lop',
    'clb',
    'ty',
    'ti',
    'le',
    'theo',
    'mon',
    'phan',
    'nguoi',
    'cac',
  };

  static const Set<String> _itemSegmentFillerWords = {
    'va',
    'voi',
    'cho',
    'cua',
    'khoan',
    'moi',
    'vua',
    'them',
  };

  static const Map<String, Set<String>> _nonPersonFollowingTokens = {
    'an': {
      'pho',
      'com',
      'lau',
      'bun',
      'mi',
      'chao',
      'banh',
      'sang',
      'trua',
      'toi',
      'chieu',
      'khuya',
      'vat',
      'nhau',
      'nuong',
      'uong',
      'che',
      'kem',
      'xoi',
      'cuon',
      'ga',
      'bo',
      'hai',
      'buffet',
      'tiec',
      'oc',
      'goi',
      'sup',
      'pizza',
    },
    'binh': {
      'gas',
      'ga',
      'nuoc',
      'sua',
      'giu',
      'hoa',
      'xang',
      'acquy',
      'oxy',
      'tra',
      'ruou',
    },
    'tra': {
      'sua',
      'da',
      'chanh',
      'dao',
      'xanh',
      'tac',
      'vai',
      'sen',
      'gung',
      'nong',
      'lai',
      'olong',
      'long',
      'cu',
    },
    'chi': {'phi', 'tieu'},
    'mai': {'moi', 'sau'},
    'hai': {'nguoi', 'ly', 'coc', 'to', 'phan', 'suat', 'cai', 'chai', 've'},
    'ba': {'nguoi', 'ly', 'coc', 'to', 'phan', 'suat', 'cai', 'chai', 've'},
    'bon': {'nguoi', 'ly', 'coc', 'to', 'phan', 'suat', 'cai', 'chai', 've'},
    'nam': {'nguoi', 'ngoai', 'nay', 'sau', 'truoc'},
    'lan': {'nay', 'truoc', 'sau', 'dau', 'cuoi'},
    'phong': {'tro', 'hop', 'khach', 'ngu'},
    'trung': {'ga', 'vit', 'cut', 'thu', 'muoi'},
    'van': {'phong'},
  };

  static const Set<String> _roleCueBeforePerson = {
    'chia',
    'cho',
    'voi',
    'cung',
    'ho',
    'gium',
    'dum',
    'muon',
    'vay',
    'no',
    'doi',
    'deu',
  };

  static const Set<String> _payerVerbsSet = {
    'tra',
    'ung',
    'dong',
    'thanh',
    'mua',
  };

  // Built-in HD01 fallback keywords (ordered from most specific / multi-word).
  static const List<({String phrase, String code})> _builtinCategories = [
    (phrase: 've may bay', code: 'TRAVEL'),
    (phrase: 'khach san', code: 'TRAVEL'),
    (phrase: 'homestay', code: 'TRAVEL'),
    (phrase: 'resort', code: 'TRAVEL'),
    (phrase: 'du lich', code: 'TRAVEL'),
    (phrase: 'nha thuoc', code: 'HEALTH'),
    (phrase: 'kham benh', code: 'HEALTH'),
    (phrase: 'benh vien', code: 'HEALTH'),
    (phrase: 'xet nghiem', code: 'HEALTH'),
    (phrase: 'khau trang', code: 'HEALTH'),
    (phrase: 'thuoc', code: 'HEALTH'),
    (phrase: 'vitamin', code: 'HEALTH'),
    (phrase: 'tien dien', code: 'UTILITIES'),
    (phrase: 'tien nuoc', code: 'UTILITIES'),
    (phrase: 'tien nha', code: 'UTILITIES'),
    (phrase: 'tien phong', code: 'UTILITIES'),
    (phrase: 'tien mang', code: 'UTILITIES'),
    (phrase: 'internet', code: 'UTILITIES'),
    (phrase: 'wifi', code: 'UTILITIES'),
    (phrase: 'binh gas', code: 'UTILITIES'),
    (phrase: 'nuoc giat', code: 'UTILITIES'),
    (phrase: 'nuoc rua chen', code: 'UTILITIES'),
    (phrase: 'giay ve sinh', code: 'UTILITIES'),
    (phrase: 'dien nuoc', code: 'UTILITIES'),
    (phrase: 'xanh sm', code: 'TRANSPORT'),
    (phrase: 'xe buyt', code: 'TRANSPORT'),
    (phrase: 've xe', code: 'TRANSPORT'),
    (phrase: 've tau', code: 'TRANSPORT'),
    (phrase: 'gui xe', code: 'TRANSPORT'),
    (phrase: 'do xang', code: 'TRANSPORT'),
    (phrase: 'cau duong', code: 'TRANSPORT'),
    (phrase: 'grab', code: 'TRANSPORT'),
    (phrase: 'taxi', code: 'TRANSPORT'),
    (phrase: 'xang', code: 'TRANSPORT'),
    (phrase: 'metro', code: 'TRANSPORT'),
    (phrase: 'xem phim', code: 'ENTERTAINMENT'),
    (phrase: 'rap phim', code: 'ENTERTAINMENT'),
    (phrase: 've phim', code: 'ENTERTAINMENT'),
    (phrase: 'khu vui choi', code: 'ENTERTAINMENT'),
    (phrase: 'hoa nhac', code: 'ENTERTAINMENT'),
    (phrase: 'karaoke', code: 'ENTERTAINMENT'),
    (phrase: 'bida', code: 'ENTERTAINMENT'),
    (phrase: 'net', code: 'ENTERTAINMENT'),
    (phrase: 'mua sam', code: 'SHOPPING'),
    (phrase: 'ao khoac', code: 'SHOPPING'),
    (phrase: 'ao thun', code: 'SHOPPING'),
    (phrase: 'quan jean', code: 'SHOPPING'),
    (phrase: 'tai nghe', code: 'SHOPPING'),
    (phrase: 'op lung', code: 'SHOPPING'),
    (phrase: 'tui xach', code: 'SHOPPING'),
    (phrase: 'giay', code: 'SHOPPING'),
    (phrase: 'balo', code: 'SHOPPING'),
    (phrase: 'di cho', code: 'GROCERIES'),
    (phrase: 'sieu thi', code: 'GROCERIES'),
    (phrase: 'bach hoa', code: 'GROCERIES'),
    (phrase: 'thit heo', code: 'GROCERIES'),
    (phrase: 'trung ga', code: 'GROCERIES'),
    (phrase: 'sua tuoi', code: 'GROCERIES'),
    (phrase: 'rau cai', code: 'GROCERIES'),
    (phrase: 'dau an', code: 'GROCERIES'),
    (phrase: 'gao', code: 'GROCERIES'),
    (phrase: 'tra sua', code: 'FOOD_DRINK'),
    (phrase: 'tra da', code: 'FOOD_DRINK'),
    (phrase: 'ca phe', code: 'FOOD_DRINK'),
    (phrase: 'banh mi', code: 'FOOD_DRINK'),
    (phrase: 'hu tieu', code: 'FOOD_DRINK'),
    (phrase: 'bun bo', code: 'FOOD_DRINK'),
    (phrase: 'banh cuon', code: 'FOOD_DRINK'),
    (phrase: 'goi cuon', code: 'FOOD_DRINK'),
    (phrase: 'sinh to', code: 'FOOD_DRINK'),
    (phrase: 'nuoc ep', code: 'FOOD_DRINK'),
    (phrase: 'nuoc ngot', code: 'FOOD_DRINK'),
    (phrase: 'nuoc suoi', code: 'FOOD_DRINK'),
    (phrase: 'an sang', code: 'FOOD_DRINK'),
    (phrase: 'an trua', code: 'FOOD_DRINK'),
    (phrase: 'an toi', code: 'FOOD_DRINK'),
    (phrase: 'an vat', code: 'FOOD_DRINK'),
    (phrase: 'com tam', code: 'FOOD_DRINK'),
    (phrase: 'lau', code: 'FOOD_DRINK'),
    (phrase: 'pho', code: 'FOOD_DRINK'),
    (phrase: 'bun', code: 'FOOD_DRINK'),
    (phrase: 'com', code: 'FOOD_DRINK'),
    (phrase: 'cafe', code: 'FOOD_DRINK'),
    (phrase: 'cf', code: 'FOOD_DRINK'),
    (phrase: 'bia', code: 'FOOD_DRINK'),
    (phrase: 'nhau', code: 'FOOD_DRINK'),
    (phrase: 'nuong', code: 'FOOD_DRINK'),
    (phrase: 'bbq', code: 'FOOD_DRINK'),
    (phrase: 'pizza', code: 'FOOD_DRINK'),
    (phrase: 'mi', code: 'FOOD_DRINK'),
    (phrase: 'oc', code: 'FOOD_DRINK'),
    (phrase: 'che', code: 'FOOD_DRINK'),
    (phrase: 'tra', code: 'FOOD_DRINK'),
    (phrase: 'nuoc', code: 'FOOD_DRINK'),
  ];

  @override
  QuickExpenseParseResult parse(
    String input, {
    List<String> knownPeople = const [],
    List<String> knownGroups = const [],
  }) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) {
      return const QuickExpenseParseResult(
        confidence: 0.0,
        intent: QuickExpenseIntent.unknown,
        ambiguityReasons: [QuickExpenseAmbiguity.emptyInput],
      );
    }

    final boundedRaw = trimmed.length > _maxInputLength
        ? trimmed.substring(0, _maxInputLength)
        : trimmed;

    final ambiguities = <String>{
      if (trimmed.length > _maxInputLength)
        QuickExpenseAmbiguity.inputTruncated,
    };
    final folded = _foldForMatching(boundedRaw);
    if (normalizeVietnameseText(folded).isEmpty) {
      return QuickExpenseParseResult(
        ambiguityReasons: [...ambiguities, QuickExpenseAmbiguity.emptyInput],
      );
    }
    // Reuse identical tokens within this call only, including repeated names.
    final tokens = <String, _SurfaceToken>{};
    final rawTokens = _tokenizeSurface(boundedRaw, tokens);
    // Keep trà (tea) distinct from trả (pay), and muốn from mượn.
    final intentText = rawTokens
        .map((t) => t.canonicalKey == _teaKey ? 'tea' : t.ascii)
        .join(' ');
    if (_unsupportedIntent.hasMatch(intentText) ||
        rawTokens.any((t) => t.canonicalKey == _wantKey)) {
      return QuickExpenseParseResult(
        intent: QuickExpenseIntent.ambiguous,
        ambiguityReasons: [
          ...ambiguities,
          QuickExpenseAmbiguity.ambiguousIntent
        ],
      );
    }

    final peopleIndex = _NameIndex.build(knownPeople, tokens);
    final groupsIndex = _NameIndex.build(knownGroups, tokens);

    final moneyOutcome = _extractMoney(folded, boundedRaw, ambiguities);

    // Never promote a surviving valid line to a total after dropping a bad one.
    if (ambiguities.contains(QuickExpenseAmbiguity.invalidAmount) ||
        ambiguities.contains(QuickExpenseAmbiguity.amountOutOfRange)) {
      return QuickExpenseParseResult(
        intent: QuickExpenseIntent.ambiguous,
        ambiguityReasons: List.unmodifiable(ambiguities),
      );
    }

    final groupExtraction = _extractGroup(
      rawTokens: rawTokens,
      groupsIndex: groupsIndex,
      ambiguities: ambiguities,
    );

    final bool hasCustomCue =
        _customCueRegex.hasMatch(folded) || moneyOutcome.hasPercentOrRatioCue;
    final bool hasSplitCue = _splitCueRegex.hasMatch(folded);

    final countText = _splitCount.firstMatch(folded)?.group(1);
    int? expectedCount;
    if (countText != null) {
      final split =
          _findFirstSplitIndex(rawTokens, groupExtraction.consumedTokenIndices);
      // Names such as Nam and Tâm can also fold to number words.
      if (split != null &&
          split + 1 < rawTokens.length &&
          rawTokens[split + 1].ascii == countText &&
          peopleIndex.lookup([rawTokens[split + 1]]) == null) {
        expectedCount = _countWords[countText] ?? int.tryParse(countText) ?? 0;
      }
    }

    // Check person-share custom split ("Lẩu 400k Bình 150k Chi 250k" or "Bình 100k, Chi 200k")
    final customShareResult = _tryAnalyzePersonShares(
      boundedRaw: boundedRaw,
      folded: folded,
      rawTokens: rawTokens,
      moneyOutcome: moneyOutcome,
      peopleIndex: peopleIndex,
      group: groupExtraction,
      expectedCount: expectedCount,
      ambiguities: ambiguities,
    );
    if (customShareResult != null) {
      return customShareResult;
    }

    // Standard single-total or additive multi-item expense analysis.
    final int? totalAmountVnd = moneyOutcome.totalAmountVnd;
    if (totalAmountVnd == null &&
        !ambiguities.contains(QuickExpenseAmbiguity.invalidAmount) &&
        !ambiguities.contains(QuickExpenseAmbiguity.amountOutOfRange) &&
        !ambiguities.contains(QuickExpenseAmbiguity.conflictingAmounts)) {
      ambiguities.add(QuickExpenseAmbiguity.missingAmount);
    }

    // Parse clause structure: payer, participants, lend/borrow vs split vs personal.
    final roleResult = _analyzeRoles(
      rawTokens: rawTokens,
      peopleIndex: peopleIndex,
      excludedTokenIndices: groupExtraction.consumedTokenIndices,
      expectedCount: expectedCount,
      hasCustomCue: hasCustomCue,
      hasSplitCue: hasSplitCue,
      hasGroup: groupExtraction.groupNameHint != null,
      ambiguities: ambiguities,
    );

    // Build description title from leftover non-role, non-group, non-money tokens.
    final String? title;
    if (moneyOutcome.additiveItems.length >= 2) {
      title = moneyOutcome.additiveItems
          .map((d) => _capitalizeFirst(d.displayName))
          .join(' + ');
    } else if (moneyOutcome.matches.length == 1 &&
        moneyOutcome.matches.first.itemNameHint != null) {
      title = _capitalizeFirst(moneyOutcome.matches.first.itemNameHint!);
    } else {
      title = _extractTitle(
        rawTokens: rawTokens,
        excludedTokenIndices: {
          ...groupExtraction.consumedTokenIndices,
          ...roleResult.consumedTokenIndices,
        },
        moneyStringsToStrip: moneyOutcome.matchedTexts,
        isLendOrBorrow: roleResult.intent == QuickExpenseIntent.lendOrBorrow,
      );
    }

    if (title == null &&
        roleResult.intent != QuickExpenseIntent.lendOrBorrow &&
        totalAmountVnd != null) {
      ambiguities.add(QuickExpenseAmbiguity.missingDescription);
    }

    final categoryCode = _classifyCategoryWithFallback(title, boundedRaw);

    final items = _buildItems(
      moneyOutcome: moneyOutcome,
      title: title,
      totalAmountVnd: totalAmountVnd,
      intent: roleResult.intent,
      categoryCode: categoryCode,
    );

    final confidence = _computeConfidence(
      totalAmountVnd: totalAmountVnd,
      title: title,
      intent: roleResult.intent,
      payerNameHint: roleResult.payerNameHint,
      payerIsCurrentUser: roleResult.payerIsCurrentUser,
      participantNameHints: roleResult.participantNameHints,
      groupNameHint: groupExtraction.groupNameHint,
      splitHint: roleResult.splitHint,
      ambiguities: ambiguities,
    );

    return QuickExpenseParseResult(
      title: title,
      totalAmountVnd: totalAmountVnd,
      payerNameHint: roleResult.payerNameHint,
      participantNameHints: List.unmodifiable(roleResult.participantNameHints),
      groupNameHint: groupExtraction.groupNameHint,
      splitHint: roleResult.splitHint,
      categoryCode: categoryCode,
      items: List.unmodifiable(items),
      confidence: confidence,
      intent: roleResult.intent,
      payerIsCurrentUser: roleResult.payerIsCurrentUser,
      includeCurrentUserInParticipants:
          roleResult.includeCurrentUserInParticipants,
      ambiguityReasons: List.unmodifiable(ambiguities),
    );
  }

  // ---------------------------------------------------------------------------
  // Money extraction (exact BigInt integer VND arithmetic)
  // ---------------------------------------------------------------------------

  _MoneyOutcome _extractMoney(
    String folded,
    String boundedRaw,
    Set<String> ambiguities,
  ) {
    // Working buffer where non-money spans are masked with spaces.
    final chars = folded.split('');
    void maskSpan(int start, int end) {
      for (var i = start; i < end && i < chars.length; i++) {
        chars[i] = ' ';
      }
    }

    var hasPercentOrRatioCue = false;

    // 1. Mask dates, times, phone numbers, percentages, and explicit ratios.
    for (final m in _isoDateRegex.allMatches(folded)) {
      maskSpan(m.start, m.end);
    }
    for (final m in _dateSlashRegex.allMatches(folded)) {
      final first = int.tryParse(m.group(1)!) ?? 0;
      final second = int.tryParse(m.group(2)!) ?? 0;
      final hasYear = m.group(3) != null;
      final looksLikeDate =
          hasYear || (first >= 1 && first <= 31 && second >= 1 && second <= 12);
      if (looksLikeDate) {
        maskSpan(m.start, m.end);
      }
    }
    for (final m in _dateWordRegex.allMatches(folded)) {
      maskSpan(m.start, m.end);
    }
    for (final m in _timeColonRegex.allMatches(folded)) {
      maskSpan(m.start, m.end);
    }
    for (final m in _timeHourRegex.allMatches(folded)) {
      maskSpan(m.start, m.end);
    }
    for (final m in _phoneRegex.allMatches(folded)) {
      maskSpan(m.start, m.end);
    }
    for (final m in _percentRegex.allMatches(folded)) {
      hasPercentOrRatioCue = true;
      maskSpan(m.start, m.end);
    }
    final hasSplitRatioContext = _splitRatioContextRegex.hasMatch(folded);
    for (final m in _ratioRegex.allMatches(folded)) {
      if (hasSplitRatioContext) {
        hasPercentOrRatioCue = true;
      }
      maskSpan(m.start, m.end);
    }

    var work = chars.join();

    for (final token in _separatedNumber.allMatches(work)) {
      final number = token.group(1)!;
      final scale = _unitScaleBig(token.group(2));
      if (!_validGrouping.hasMatch(number) &&
          !(_singleDecimal.hasMatch(number) &&
              scale != null &&
              scale > BigInt.one)) {
        ambiguities.add(QuickExpenseAmbiguity.invalidAmount);
      }
    }

    // 2. Detect explicit negative / zero money expressions before positive spans.
    for (final m in _negativeMoneyRegex.allMatches(work)) {
      ambiguities.add(QuickExpenseAmbiguity.invalidAmount);
      maskSpan(m.start, m.end);
    }
    work = chars.join();
    for (final m in _zeroMoneyRegex.allMatches(work)) {
      ambiguities.add(QuickExpenseAmbiguity.invalidAmount);
      maskSpan(m.start, m.end);
    }
    work = chars.join();

    final matches = <_MoneyMatch>[];

    // 3. Per-unit pricing: "2 ly tra sua 35k/ly"
    for (final m in _perUnitRegex.allMatches(work)) {
      final qty = int.tryParse(m.group(1)!);
      final numRaw = m.group(4)!;
      final unit = m.group(5);
      if (qty == null || qty <= 0) {
        ambiguities.add(QuickExpenseAmbiguity.invalidAmount);
        maskSpan(m.start, m.end);
        continue;
      }
      final unitPrice = _parseScaledVnd(numRaw, unit, ambiguities);
      if (unitPrice != null) {
        final totalBig = BigInt.from(unitPrice) * BigInt.from(qty);
        if (totalBig > _maxSafeVndBig) {
          ambiguities.add(QuickExpenseAmbiguity.amountOutOfRange);
        } else {
          final itemDescFolded = m.group(3)?.trim();
          final rawPerUnitMatch = _perUnitRegexRawMatch(boundedRaw, m.group(0)!);
          matches.add(_MoneyMatch(
            start: m.start,
            end: m.end,
            amountVnd: totalBig.toInt(),
            quantity: qty,
            unitPriceVnd: unitPrice,
            rawText: m.group(0)!,
            itemNameHint: rawPerUnitMatch ??
                ((itemDescFolded != null && itemDescFolded.isNotEmpty)
                    ? itemDescFolded
                    : null),
          ));
        }
      }
      maskSpan(m.start, m.end);
    }
    work = chars.join();

    // Helper to collect money matches in priority order without overlap.
    void collectPattern(
      RegExp regex,
      int? Function(RegExpMatch m) converter, {
      bool checkMultiplier = true,
      bool skipCompactIfNounFollows = false,
    }) {
      for (final m in regex.allMatches(work)) {
        if (skipCompactIfNounFollows) {
          final hasSpace = m.group(0)!.contains(' ');
          final after = work.substring(m.end);
          if (hasSpace && _afterCompactStopNounRegex.hasMatch(after)) {
            continue;
          }
        }
        final baseAmount = converter(m);
        var matchStart = m.start;
        var matchEnd = m.end;
        if (baseAmount == null) {
          maskSpan(matchStart, matchEnd);
          continue;
        }

        var qty = 1;
        int? unitPrice;
        var finalAmount = baseAmount;

        if (checkMultiplier) {
          final post = _postfixMultRegex.firstMatch(work.substring(matchEnd));
          if (post != null) {
            final parsedQty = int.tryParse(post.group(1)!);
            if (parsedQty == null || parsedQty <= 0) {
              ambiguities.add(QuickExpenseAmbiguity.invalidAmount);
              maskSpan(matchStart, matchEnd + post.end);
              continue;
            }
            qty = parsedQty;
            unitPrice = baseAmount;
            final scaled = BigInt.from(baseAmount) * BigInt.from(qty);
            if (scaled > _maxSafeVndBig) {
              ambiguities.add(QuickExpenseAmbiguity.amountOutOfRange);
              maskSpan(matchStart, matchEnd + post.end);
              continue;
            }
            finalAmount = scaled.toInt();
            matchEnd += post.end;
          } else {
            final prefixSub = work.substring(0, matchStart);
            final pre = _prefixMultRegex.firstMatch(prefixSub);
            if (pre != null) {
              final qStr = pre.group(1) ?? pre.group(2);
              final parsedQty = qStr == null ? null : int.tryParse(qStr);
              if (parsedQty == null || parsedQty <= 0) {
                ambiguities.add(QuickExpenseAmbiguity.invalidAmount);
                maskSpan(pre.start, matchEnd);
                continue;
              }
              qty = parsedQty;
              unitPrice = baseAmount;
              final scaled = BigInt.from(baseAmount) * BigInt.from(qty);
              if (scaled > _maxSafeVndBig) {
                ambiguities.add(QuickExpenseAmbiguity.amountOutOfRange);
                maskSpan(pre.start, matchEnd);
                continue;
              }
              finalAmount = scaled.toInt();
              // Adjust start past any leading separator captured by group(0).
              var adjustedStart = pre.start;
              while (adjustedStart < matchStart &&
                  (work[adjustedStart] == ' ' ||
                      work[adjustedStart] == ',' ||
                      work[adjustedStart] == ';' ||
                      work[adjustedStart] == '+' ||
                      work[adjustedStart] == '(')) {
                adjustedStart++;
              }
              matchStart = adjustedStart;
            }
          }
        }

        matches.add(_MoneyMatch(
          start: matchStart,
          end: matchEnd,
          amountVnd: finalAmount,
          quantity: qty,
          unitPriceVnd: unitPrice,
          rawText: work.substring(matchStart, matchEnd),
        ));
        maskSpan(matchStart, matchEnd);
      }
      work = chars.join();
    }

    // 4a. "1 trieu ruoi", "1 tr ruoi", "1 cu ruoi"
    collectPattern(_ruoiMoneyRegex, (m) {
      final whole = BigInt.tryParse(m.group(1)!);
      final scale = _unitScaleBig(m.group(2));
      if (whole == null || whole <= BigInt.zero || scale == null) {
        ambiguities.add(QuickExpenseAmbiguity.invalidAmount);
        return null;
      }
      final val = whole * scale + (scale ~/ BigInt.two);
      if (val > _maxSafeVndBig) {
        ambiguities.add(QuickExpenseAmbiguity.amountOutOfRange);
        return null;
      }
      return val.toInt();
    });

    // 4b. Compact shorthand: "1tr5", "1tr25", "120k5", "1 cu 5"
    collectPattern(_compactMoneyRegex, (m) {
      final whole = BigInt.tryParse(m.group(1)!);
      final unit = m.group(2)!;
      final fracStr = m.group(3)!;
      final scale = _unitScaleBig(unit);
      if (whole == null || whole <= BigInt.zero || scale == null) {
        ambiguities.add(QuickExpenseAmbiguity.invalidAmount);
        return null;
      }
      final fracVal = BigInt.tryParse(fracStr);
      if (fracVal == null) {
        ambiguities.add(QuickExpenseAmbiguity.invalidAmount);
        return null;
      }
      final divisor = BigInt.from(10).pow(fracStr.length);
      if (scale < divisor) {
        ambiguities.add(QuickExpenseAmbiguity.invalidAmount);
        return null;
      }
      final val = whole * scale + fracVal * (scale ~/ divisor);
      if (val > _maxSafeVndBig) {
        ambiguities.add(QuickExpenseAmbiguity.amountOutOfRange);
        return null;
      }
      return val.toInt();
    }, skipCompactIfNounFollows: true);

    // 4c. Thousands-grouped + scale: "1.500k", "1,500k"
    collectPattern(_groupedScaledMoneyRegex, (m) {
      final digits = m.group(1)!.replaceAll(RegExp(r'[.,]'), '');
      final whole = BigInt.tryParse(digits);
      final scale = _unitScaleBig(m.group(2));
      if (whole == null || whole <= BigInt.zero || scale == null) {
        ambiguities.add(QuickExpenseAmbiguity.invalidAmount);
        return null;
      }
      final val = whole * scale;
      if (val > _maxSafeVndBig) {
        ambiguities.add(QuickExpenseAmbiguity.amountOutOfRange);
        return null;
      }
      return val.toInt();
    });

    // 4d. Decimal + scale: "1.5tr", "1,5 tr", "12.5k"
    collectPattern(_decimalScaledMoneyRegex, (m) {
      return _parseScaledVnd(m.group(1)!, m.group(2), ambiguities);
    });

    // 4e. Integer + scale: "120k", "200 nghin", "1 cu", "2tr"
    collectPattern(_intScaledMoneyRegex, (m) {
      final whole = BigInt.tryParse(m.group(1)!);
      final scale = _unitScaleBig(m.group(2));
      if (whole == null || whole <= BigInt.zero || scale == null) {
        ambiguities.add(QuickExpenseAmbiguity.invalidAmount);
        return null;
      }
      final val = whole * scale;
      if (val > _maxSafeVndBig) {
        ambiguities.add(QuickExpenseAmbiguity.amountOutOfRange);
        return null;
      }
      return val.toInt();
    });

    // 4f. Thousands-grouped VND: "50.000", "1.500.000đ"
    collectPattern(_groupedVndMoneyRegex, (m) {
      final digits = m.group(1)!.replaceAll(RegExp(r'[.,]'), '');
      final val = BigInt.tryParse(digits);
      if (val == null || val <= BigInt.zero) {
        ambiguities.add(QuickExpenseAmbiguity.invalidAmount);
        return null;
      }
      if (val > _maxSafeVndBig) {
        ambiguities.add(QuickExpenseAmbiguity.amountOutOfRange);
        return null;
      }
      return val.toInt();
    });

    // 4g. Explicit VND currency suffix: "50000₫", "50000 vnd", "50000d"
    collectPattern(_explicitVndRegex, (m) {
      final digits = m.group(1)!;
      final rawMatch = m.group(0)!;
      final val = BigInt.tryParse(digits);
      if (val == null || val <= BigInt.zero) {
        ambiguities.add(QuickExpenseAmbiguity.invalidAmount);
        return null;
      }
      // Guard against "3d" in "phim 3d" when suffix is ASCII 'd' and value < 100.
      if (!rawMatch.contains('₫') &&
          !rawMatch.contains('vnd') &&
          val < BigInt.from(100)) {
        return null;
      }
      if (val > _maxSafeVndBig) {
        ambiguities.add(QuickExpenseAmbiguity.amountOutOfRange);
        return null;
      }
      return val.toInt();
    });

    // 4h. Bare integer >= 1000 without suffix
    collectPattern(_bareLargeIntRegex, (m) {
      final val = BigInt.tryParse(m.group(1)!);
      if (val == null || val <= BigInt.zero) return null;
      if (val > _maxSafeVndBig) {
        ambiguities.add(QuickExpenseAmbiguity.amountOutOfRange);
        return null;
      }
      return val.toInt();
    });

    if (_badSuffix.hasMatch(work)) {
      ambiguities.add(QuickExpenseAmbiguity.invalidAmount);
    }
    matches.sort((a, b) => a.start.compareTo(b.start));

    if (matches.isEmpty) {
      return _MoneyOutcome(
        totalAmountVnd: null,
        matches: const [],
        additiveItems: const [],
        matchedTexts: const [],
        hasPercentOrRatioCue: hasPercentOrRatioCue,
      );
    }

    if (matches.length == 1) {
      final single = matches.first;
      return _MoneyOutcome(
        totalAmountVnd: single.amountVnd,
        matches: matches,
        additiveItems: const [],
        matchedTexts: [single.rawText],
        hasPercentOrRatioCue: hasPercentOrRatioCue,
      );
    }

    // Multiple amounts found: check if they form a clean additive multi-item list
    // (e.g., "Pho 60k + Tra da 10k chia Binh", "Bun bo 50k, ca phe 30k").
    final additive = _tryBuildAdditiveItems(folded, boundedRaw, matches);
    if (additive != null) {
      var sumBig = BigInt.zero;
      for (final item in additive) {
        sumBig += BigInt.from(item.lineTotalVnd);
      }
      if (sumBig > _maxSafeVndBig) {
        ambiguities.add(QuickExpenseAmbiguity.amountOutOfRange);
        return _MoneyOutcome(
          totalAmountVnd: null,
          matches: matches,
          additiveItems: const [],
          matchedTexts: [for (final m in matches) m.rawText],
          hasPercentOrRatioCue: hasPercentOrRatioCue,
        );
      }
      return _MoneyOutcome(
        totalAmountVnd: sumBig.toInt(),
        matches: matches,
        additiveItems: additive,
        matchedTexts: [for (final m in matches) m.rawText],
        hasPercentOrRatioCue: hasPercentOrRatioCue,
      );
    }

    // Do not guess total when multiple amounts conflict without additive structure.
    // (Person-share CUSTOM splits like "Lẩu 400k Bình 150k Chi 250k" are handled
    // separately in _tryAnalyzePersonShares before this conflict stands.)
    ambiguities.add(QuickExpenseAmbiguity.conflictingAmounts);
    return _MoneyOutcome(
      totalAmountVnd: null,
      matches: matches,
      additiveItems: const [],
      matchedTexts: [for (final m in matches) m.rawText],
      hasPercentOrRatioCue: hasPercentOrRatioCue,
    );
  }

  List<_AdditiveItemDraft>? _tryBuildAdditiveItems(
    String folded,
    String boundedRaw,
    List<_MoneyMatch> matches,
  ) {
    // Each gap between consecutive money matches must contain an explicit
    // additive separator ('+', ',', ';', or 'va') and descriptive words.
    final drafts = <_AdditiveItemDraft>[];
    final rawTokens = _tokenizeSurface(boundedRaw);
    var cursor = 0;

    for (var i = 0; i < matches.length; i++) {
      final m = matches[i];
      var segment = folded.substring(cursor, m.start);
      if (i > 0) {
        if (!_multiItemSplitRegex.hasMatch(segment)) {
          return null;
        }
        // Strip leading separator.
        segment = segment.replaceFirst(
          RegExp(r'^\s*(?:\+|,|;|\bva\b)\s*'),
          '',
        );
      }
      final nameHint = m.itemNameHint ?? _cleanItemSegmentName(segment);
      if (nameHint == null || nameHint.isEmpty) {
        return null;
      }
      final displayName =
          _restoreVietnameseDisplay(nameHint, rawTokens) ?? nameHint;
      drafts.add(_AdditiveItemDraft(
        foldedName: nameHint,
        displayName: displayName,
        lineTotalVnd: m.amountVnd,
        quantity: m.quantity,
        unitPriceVnd: m.unitPriceVnd,
      ));
      cursor = m.end;
    }

    return drafts.length >= 2 ? drafts : null;
  }

  String? _perUnitRegexRawMatch(String boundedRaw, String foldedMatched) {
    final m = _perUnitRegex.firstMatch(foldedMatched);
    if (m == null) return null;
    final foldedDesc = m.group(3)?.trim();
    if (foldedDesc == null || foldedDesc.isEmpty) return null;
    final rawTokens = _tokenizeSurface(boundedRaw);
    return _restoreVietnameseDisplay(foldedDesc, rawTokens) ?? foldedDesc;
  }

  String? _restoreVietnameseDisplay(
    String foldedPhrase,
    List<_SurfaceToken> rawTokens,
  ) {
    final targetWords = foldedPhrase
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    if (targetWords.isEmpty) return null;
    final targetAscii = targetWords.map(normalizeVietnameseText).toList();
    for (var i = 0; i <= rawTokens.length - targetAscii.length; i++) {
      var allMatch = true;
      for (var j = 0; j < targetAscii.length; j++) {
        if (rawTokens[i + j].ascii != targetAscii[j]) {
          allMatch = false;
          break;
        }
      }
      if (allMatch) {
        return [
          for (var j = 0; j < targetAscii.length; j++) rawTokens[i + j].raw,
        ].join(' ');
      }
    }
    return null;
  }

  String? _cleanItemSegmentName(String foldedSegment) {
    final cleaned = foldedSegment
        .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty && !_itemSegmentFillerWords.contains(w))
        .join(' ');
    return cleaned.isEmpty ? null : cleaned;
  }

  int? _parseScaledVnd(
    String numberRaw,
    String? unit,
    Set<String> ambiguities,
  ) {
    final normalized = numberRaw.replaceAll(',', '.');
    final dotIdx = normalized.indexOf('.');
    final scale = _unitScaleBig(unit) ?? BigInt.one;

    if (dotIdx < 0) {
      final whole = BigInt.tryParse(normalized);
      if (whole == null || whole <= BigInt.zero) {
        ambiguities.add(QuickExpenseAmbiguity.invalidAmount);
        return null;
      }
      final val = whole * scale;
      if (val > _maxSafeVndBig) {
        ambiguities.add(QuickExpenseAmbiguity.amountOutOfRange);
        return null;
      }
      return val.toInt();
    }

    final intPartStr = normalized.substring(0, dotIdx);
    final fracPartStr = normalized.substring(dotIdx + 1);
    if (intPartStr.isEmpty || fracPartStr.isEmpty) {
      ambiguities.add(QuickExpenseAmbiguity.invalidAmount);
      return null;
    }

    final divisor = BigInt.from(10).pow(fracPartStr.length);
    if (scale < divisor) {
      // Sub-VND fraction such as "1.2345k" is invalid for integer VND.
      ambiguities.add(QuickExpenseAmbiguity.invalidAmount);
      return null;
    }
    final combinedDigits = BigInt.tryParse('$intPartStr$fracPartStr');
    if (combinedDigits == null || combinedDigits <= BigInt.zero) {
      ambiguities.add(QuickExpenseAmbiguity.invalidAmount);
      return null;
    }
    final val = combinedDigits * (scale ~/ divisor);
    if (val > _maxSafeVndBig) {
      ambiguities.add(QuickExpenseAmbiguity.amountOutOfRange);
      return null;
    }
    return val.toInt();
  }

  static BigInt? _unitScaleBig(String? unit) {
    switch (unit) {
      case 'ty':
        return BigInt.from(1000000000);
      case 'tr':
      case 'trieu':
      case 'cu':
        return BigInt.from(1000000);
      case 'k':
      case 'nghin':
      case 'ngan':
      case 'ng':
        return BigInt.from(1000);
      case 'vnd':
      case '₫':
      case null:
        return BigInt.one;
      default:
        return null;
    }
  }

  // ---------------------------------------------------------------------------
  // Person-share custom split detector ("Lẩu 400k Bình 150k Chi 250k")
  // ---------------------------------------------------------------------------

  QuickExpenseParseResult? _tryAnalyzePersonShares({
    required String boundedRaw,
    required String folded,
    required List<_SurfaceToken> rawTokens,
    required _MoneyOutcome moneyOutcome,
    required _NameIndex peopleIndex,
    required _GroupExtraction group,
    required int? expectedCount,
    required Set<String> ambiguities,
  }) {
    if (moneyOutcome.matches.length < 2 || peopleIndex.isEmpty) {
      return null;
    }

    final groupTokenIndices = group.consumedTokenIndices;
    // Check if at least 2 money matches are immediately preceded by a known person.
    final shareEntries = <({String person, int amountVnd, int tokenIndex})>[];
    final nonShareMoney = <_MoneyMatch>[];

    for (final mm in moneyOutcome.matches) {
      final tokenIdxBefore = _findLastTokenIndexBeforeText(
        rawTokens,
        folded,
        mm.start,
        groupTokenIndices,
      );
      if (tokenIdxBefore != null) {
        final matchRes = _matchPersonAt(
          rawTokens: rawTokens,
          startIndex: tokenIdxBefore,
          peopleIndex: peopleIndex,
          allowBackwardSingleToken: true,
        );
        if (matchRes != null && matchRes.isAmbiguous) {
          ambiguities.add(QuickExpenseAmbiguity.ambiguousPersonMatch);
        }
        if (matchRes != null && matchRes.resolvedName != null) {
          shareEntries.add((
            person: matchRes.resolvedName!,
            amountVnd: mm.amountVnd,
            tokenIndex: matchRes.startIndex,
          ));
          continue;
        }
      }
      nonShareMoney.add(mm);
    }

    if (shareEntries.length < 2) {
      return null;
    }

    // Clear the generic conflictingAmounts warning since we matched person shares.
    ambiguities.remove(QuickExpenseAmbiguity.conflictingAmounts);

    var sharesSum = BigInt.zero;
    final participants = <String>[];
    final seenP = <String>{};
    final items = <QuickExpenseItem>[];
    // The amounts determine the beneficiaries, not who paid the bill.
    final roles = _analyzeRoles(
      rawTokens: rawTokens,
      peopleIndex: peopleIndex,
      excludedTokenIndices: groupTokenIndices,
      hasCustomCue: true,
      hasSplitCue: false,
      hasGroup: group.groupNameHint != null,
      ambiguities: ambiguities,
      expectedCount: null,
    );
    final excludedIndices = <int>{
      ...groupTokenIndices,
      ...roles.consumedTokenIndices
    };

    for (final entry in shareEntries) {
      sharesSum += BigInt.from(entry.amountVnd);
      if (seenP.add(entry.person)) {
        participants.add(entry.person);
      }
      excludedIndices.add(entry.tokenIndex);
    }

    final mismatch =
        expectedCount != null && expectedCount != participants.length;
    if (mismatch)
      ambiguities.add(QuickExpenseAmbiguity.participantCountMismatch);
    final splitHint = mismatch ? null : QuickExpenseSplitHint.custom;

    int? totalAmountVnd;
    if (nonShareMoney.isEmpty) {
      if (sharesSum > _maxSafeVndBig) {
        ambiguities.add(QuickExpenseAmbiguity.amountOutOfRange);
      } else {
        totalAmountVnd = sharesSum.toInt();
      }
    } else if (nonShareMoney.length == 1) {
      final leadingTotal = BigInt.from(nonShareMoney.first.amountVnd);
      if (leadingTotal == sharesSum && leadingTotal <= _maxSafeVndBig) {
        totalAmountVnd = leadingTotal.toInt();
      } else {
        // Leading total conflicts with sum of individual shares -> never fabricate.
        ambiguities.add(QuickExpenseAmbiguity.conflictingAmounts);
        totalAmountVnd = null;
      }
    } else {
      ambiguities.add(QuickExpenseAmbiguity.conflictingAmounts);
      totalAmountVnd = null;
    }

    final title = _extractTitle(
      rawTokens: rawTokens,
      excludedTokenIndices: excludedIndices,
      moneyStringsToStrip: moneyOutcome.matchedTexts,
      isLendOrBorrow: false,
    );
    final categoryCode = _classifyCategoryWithFallback(title, boundedRaw);

    if (totalAmountVnd != null) {
      for (final entry in shareEntries) {
        items.add(QuickExpenseItem(
          name: title ?? entry.person,
          lineTotalVnd: entry.amountVnd,
          categoryCode: categoryCode,
          participantNameHints: [entry.person],
        ));
      }
    }

    final confidence = _computeConfidence(
      totalAmountVnd: totalAmountVnd,
      title: title,
      intent: QuickExpenseIntent.customSplit,
      payerNameHint: roles.payerNameHint,
      payerIsCurrentUser: roles.payerIsCurrentUser,
      participantNameHints: participants,
      groupNameHint: group.groupNameHint,
      splitHint: splitHint,
      ambiguities: ambiguities,
    );

    return QuickExpenseParseResult(
      title: title,
      totalAmountVnd: totalAmountVnd,
      payerNameHint: roles.payerNameHint,
      participantNameHints: List.unmodifiable(participants),
      groupNameHint: group.groupNameHint,
      splitHint: splitHint,
      categoryCode: categoryCode,
      items: List.unmodifiable(items),
      confidence: confidence,
      intent: QuickExpenseIntent.customSplit,
      payerIsCurrentUser: roles.payerIsCurrentUser,
      includeCurrentUserInParticipants: false,
      ambiguityReasons: List.unmodifiable(ambiguities),
    );
  }

  int? _findLastTokenIndexBeforeText(
    List<_SurfaceToken> rawTokens,
    String folded,
    int moneyStartInFolded,
    Set<int> excluded,
  ) {
    final prefix = folded.substring(0, moneyStartInFolded).trimRight();
    if (prefix.isEmpty) return null;
    final words = prefix
        .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    if (words.isEmpty) return null;
    final targetAscii = words.last;
    // Find matching token index from the end whose position precedes the money.
    for (var i = rawTokens.length - 1; i >= 0; i--) {
      if (excluded.contains(i)) continue;
      if (rawTokens[i].ascii == targetAscii) {
        return i;
      }
    }
    return null;
  }

  // ---------------------------------------------------------------------------
  // Group extraction
  // ---------------------------------------------------------------------------

  _GroupExtraction _extractGroup({
    required List<_SurfaceToken> rawTokens,
    required _NameIndex groupsIndex,
    required Set<String> ambiguities,
  }) {
    final consumed = <int>{};

    // 1. Check explicit group cue words ("nhom", "group", "team", "lop", "clb", "phong").
    for (var i = 0; i < rawTokens.length; i++) {
      final tok = rawTokens[i].ascii;
      if (!_groupCueRegex.hasMatch(tok)) continue;
      // "phong" is only a group cue if it matches a known group or isn't "tien phong / phong tro".
      if (tok == 'phong' &&
          ((i > 0 && rawTokens[i - 1].ascii == 'tien') ||
              (i + 1 < rawTokens.length && rawTokens[i + 1].ascii == 'tro'))) {
        continue;
      }

      if (i + 1 >= rawTokens.length) continue;

      // Try matching against knownGroups starting at i + 1 (longest match first).
      if (!groupsIndex.isEmpty) {
        final match = _matchKnownPhraseAt(rawTokens, i + 1, groupsIndex);
        if (match != null) {
          if (match.isAmbiguous) {
            ambiguities.add(QuickExpenseAmbiguity.ambiguousGroupMatch);
            consumed.add(i);
            for (var k = i + 1; k <= match.endIndex; k++) {
              consumed.add(k);
            }
            return _GroupExtraction(null, consumed);
          }
          if (match.resolvedName != null) {
            consumed.add(i);
            for (var k = i + 1; k <= match.endIndex; k++) {
              consumed.add(k);
            }
            return _GroupExtraction(match.resolvedName, consumed);
          }
        }
      }

      // If knownGroups had no match (or is empty), capture raw group phrase if non-money/non-split.
      if (tok == 'nhom' || tok == 'group' || tok == 'team') {
        final rawGroupTokens = <String>[];
        var j = i + 1;
        while (j < rawTokens.length && rawGroupTokens.length < 4) {
          final w = rawTokens[j];
          if (_isMoneyLikeToken(w.ascii) ||
              w.ascii == 'chia' ||
              w.ascii == 'tra' ||
              w.ascii == 'muon') {
            break;
          }
          rawGroupTokens.add(w.raw);
          consumed.add(j);
          j++;
        }
        if (rawGroupTokens.isNotEmpty) {
          consumed.add(i);
          final joined = rawGroupTokens.join(' ');
          if (!groupsIndex.isEmpty) {
            // Check partial/prefix ambiguity against knownGroups.
            final partial = groupsIndex.matchPrefixOrContains(joined);
            if (partial.length > 1) {
              ambiguities.add(QuickExpenseAmbiguity.ambiguousGroupMatch);
              return _GroupExtraction(null, consumed);
            }
            if (partial.length == 1) {
              return _GroupExtraction(partial.first, consumed);
            }
          }
          return _GroupExtraction(_capitalizeFirst(joined), consumed);
        }
      }
    }

    // 2. Fallback: exact multi-word match against knownGroups anywhere in text.
    if (!groupsIndex.isEmpty) {
      for (var i = 0; i < rawTokens.length; i++) {
        final match = _matchKnownPhraseAt(
          rawTokens,
          i,
          groupsIndex,
          requireMultiWordOrFullExact: true,
        );
        if (match != null && !match.isAmbiguous && match.resolvedName != null) {
          for (var k = i; k <= match.endIndex; k++) {
            consumed.add(k);
          }
          return _GroupExtraction(match.resolvedName, consumed);
        }
      }
    }

    return _GroupExtraction(null, consumed);
  }

  // ---------------------------------------------------------------------------
  // Intent, Payer & Participant Role Analysis
  // ---------------------------------------------------------------------------

  _RoleAnalysis _analyzeRoles({
    required List<_SurfaceToken> rawTokens,
    required _NameIndex peopleIndex,
    required Set<int> excludedTokenIndices,
    required int? expectedCount,
    required bool hasCustomCue,
    required bool hasSplitCue,
    required bool hasGroup,
    required Set<String> ambiguities,
  }) {
    // Identify all candidate person occurrences along with their token spans.
    final personMentions = <_PersonMention>[];
    final consumedByPersons = <int>{};
    var sawAmbiguousPerson = false;

    var i = 0;
    while (i < rawTokens.length) {
      if (excludedTokenIndices.contains(i)) {
        i++;
        continue;
      }

      if (expectedCount != null && i > 0 && rawTokens[i - 1].ascii == 'chia') {
        consumedByPersons.add(i);
        i += 1;
        continue;
      }

      // Skip common non-person collocations unless immediately in a strong role.
      final tok = rawTokens[i];
      if (_isProtectedNonPersonToken(rawTokens, i)) {
        i++;
        continue;
      }

      final match = _matchPersonAt(
        rawTokens: rawTokens,
        startIndex: i,
        peopleIndex: peopleIndex,
      );
      if (match != null) {
        if (match.isAmbiguous) {
          sawAmbiguousPerson = true;
          ambiguities.add(QuickExpenseAmbiguity.ambiguousPersonMatch);
          for (var k = match.startIndex; k <= match.endIndex; k++) {
            consumedByPersons.add(k);
          }
          i = match.endIndex + 1;
          continue;
        }
        if (match.resolvedName != null) {
          personMentions.add(_PersonMention(
            name: match.resolvedName!,
            startIndex: match.startIndex,
            endIndex: match.endIndex,
          ));
          for (var k = match.startIndex; k <= match.endIndex; k++) {
            consumedByPersons.add(k);
          }
          i = match.endIndex + 1;
          continue;
        }
      }

      // Fallback when knownPeople has no match (e.g. empty knownPeople):
      // Extract capitalized person names in explicit grammatical person slots.
      if (_isStrongGrammaticalPersonToken(rawTokens, i)) {
        personMentions.add(_PersonMention(
          name: tok.raw,
          startIndex: i,
          endIndex: i,
        ));
        consumedByPersons.add(i);
      }

      i++;
    }

    // Locate key clause indices.
    final splitIdx = _findFirstSplitIndex(rawTokens, excludedTokenIndices);
    final lendVerbIdx = _findVerbIndex(rawTokens, _lendVerbRegex);
    final payForVerbIdx = _findVerbPhraseIndex(rawTokens, _payForVerbRegex);
    final payerVerbIdx = _findPayerActionVerbIndex(
      rawTokens,
      {
        ...excludedTokenIndices,
        ...consumedByPersons,
      },
      beforeIndex: splitIdx,
    );

    // 1. Check lend / borrow / pay-for intent (`PAYER_LENDS_ALL`).
    if (lendVerbIdx != null || payForVerbIdx != null) {
      final verbIdx = payForVerbIdx?.start ?? lendVerbIdx!;
      final isPayFor = payForVerbIdx != null;
      final beforeVerb = personMentions
          .where((m) => m.endIndex < verbIdx)
          .toList();
      final afterVerb = personMentions
          .where((m) => m.startIndex > (payForVerbIdx?.end ?? verbIdx))
          .toList();

      final selfBefore = _hasSelfPronounInRange(rawTokens, 0, verbIdx);
      final selfAfter = _hasSelfPronounInRange(
        rawTokens,
        (payForVerbIdx?.end ?? verbIdx) + 1,
        rawTokens.length,
      );
      final hasChoBeforeVerb =
          verbIdx > 0 && _hasWordInRange(rawTokens, 'cho', 0, verbIdx);

      String? payerName;
      var payerIsCurrentUser = false;
      final participants = <String>[];
      var includeCurrentUser = false;

      if (isPayFor) {
        // e.g., "An tra ho Binh 200k", "Binh tra ho 200k", "tra ho Binh 200k"
        if (beforeVerb.isNotEmpty) {
          payerName = beforeVerb.first.name;
          if (afterVerb.isNotEmpty) {
            for (final p in afterVerb) {
              if (!participants.contains(p.name) && p.name != payerName) {
                participants.add(p.name);
              }
            }
          } else {
            includeCurrentUser = true;
          }
        } else if (afterVerb.isNotEmpty) {
          payerIsCurrentUser = true;
          for (final p in afterVerb) {
            if (!participants.contains(p.name)) {
              participants.add(p.name);
            }
          }
        } else if (selfAfter || selfBefore) {
          payerIsCurrentUser = selfBefore;
        }
      } else {
        // lendVerbIdx ("muon", "vay", "no")
        // Cases:
        // a) "cho Binh muon 200k" / "An cho Binh muon 200k"
        if (hasChoBeforeVerb && beforeVerb.isNotEmpty) {
          if (beforeVerb.length >= 2) {
            payerName = beforeVerb.first.name;
            participants.add(beforeVerb[1].name);
          } else {
            // Check if "cho" comes before the person ("cho Binh muon")
            final choIdx = _findWordIndexBefore(rawTokens, 'cho', verbIdx);
            if (choIdx != null && beforeVerb.first.startIndex > choIdx) {
              payerIsCurrentUser = true;
              participants.add(beforeVerb.first.name);
            } else {
              // "Binh cho minh muon 200k"
              payerName = beforeVerb.first.name;
              includeCurrentUser = true;
            }
          }
        } else if (beforeVerb.isNotEmpty && afterVerb.isNotEmpty) {
          // "Binh muon An 200k" -> borrower Binh, lender An
          payerName = afterVerb.first.name;
          for (final p in beforeVerb) {
            if (!participants.contains(p.name) && p.name != payerName) {
              participants.add(p.name);
            }
          }
        } else if (beforeVerb.isNotEmpty) {
          // "Binh muon 200k", "Binh no minh 200k" -> Binh owes current user
          payerIsCurrentUser = true;
          for (final p in beforeVerb) {
            if (!participants.contains(p.name)) {
              participants.add(p.name);
            }
          }
        } else if (afterVerb.isNotEmpty) {
          // "muon Binh 200k", "toi muon Binh 200k", "no Binh 200k" -> Binh lent current user
          payerName = afterVerb.first.name;
          includeCurrentUser = true;
        } else if (selfBefore || selfAfter) {
          payerIsCurrentUser = false;
          includeCurrentUser = true;
        }
      }

      if ((payerName == null && !payerIsCurrentUser) ||
          (participants.isEmpty && !includeCurrentUser)) {
        ambiguities.add(QuickExpenseAmbiguity.ambiguousIntent);
      }
      final consumed = <int>{
        ...consumedByPersons,
        if (payForVerbIdx != null)
          for (var k = payForVerbIdx.start; k <= payForVerbIdx.end; k++) k
        else
          verbIdx,
      };

      return _RoleAnalysis(
        intent: QuickExpenseIntent.lendOrBorrow,
        payerNameHint: payerName,
        payerIsCurrentUser: payerIsCurrentUser,
        participantNameHints: participants,
        includeCurrentUserInParticipants: includeCurrentUser,
        splitHint: QuickExpenseSplitHint.payerLendsAll,
        consumedTokenIndices: consumed,
      );
    }

    // 2. Check split / group expense (`EQUAL` or `CUSTOM`).
    if (hasCustomCue || hasSplitCue || hasGroup) {
      String? payerName;
      var payerIsCurrentUser = true;
      final participants = <String>[];
      var includeCurrentUser = false;

      if (payerVerbIdx != null) {
        final selfPayer = _hasSelfPronounInRange(rawTokens, 0, payerVerbIdx);
        final beforePayer = personMentions
            .where((m) => m.endIndex < payerVerbIdx)
            .toList();
        if (!selfPayer && beforePayer.isNotEmpty) {
          payerName = beforePayer.first.name;
          payerIsCurrentUser = false;
        } else {
          payerIsCurrentUser = true;
        }
      }

      if (splitIdx != null) {
        for (final m in personMentions) {
          if (m.startIndex > splitIdx && !participants.contains(m.name)) {
            participants.add(m.name);
          }
        }
        if (payerIsCurrentUser) {
          includeCurrentUser = true;
        }
      } else {
        for (final m in personMentions) {
          if (m.name != payerName && !participants.contains(m.name)) {
            participants.add(m.name);
          }
        }
        if (hasGroup && participants.isEmpty) {
          includeCurrentUser = true;
        }
      }

      final mismatch = expectedCount != null &&
          expectedCount != participants.length + (includeCurrentUser ? 1 : 0);
      if (mismatch)
        ambiguities.add(QuickExpenseAmbiguity.participantCountMismatch);
      final splitHint = hasCustomCue
          ? QuickExpenseSplitHint.custom
          : QuickExpenseSplitHint.equal;
      final intent = hasCustomCue
          ? QuickExpenseIntent.customSplit
          : QuickExpenseIntent.splitExpense;

      final consumed = <int>{...consumedByPersons};
      if (payerVerbIdx != null) {
        consumed.add(payerVerbIdx);
      }
      if (splitIdx != null) {
        for (var k = splitIdx; k < rawTokens.length; k++) {
          if (!excludedTokenIndices.contains(k)) {
            // Consume split keyword and participants after split cue.
            if (k == splitIdx ||
                rawTokens[k].ascii == 'doi' ||
                rawTokens[k].ascii == 'deu' ||
                rawTokens[k].ascii == 'chung' ||
                rawTokens[k].ascii == 'cho' ||
                rawTokens[k].ascii == 'va' ||
                rawTokens[k].ascii == 'voi' ||
                consumedByPersons.contains(k)) {
              consumed.add(k);
            } else if (!hasCustomCue &&
                !_selfPronouns.contains(rawTokens[k].ascii) &&
                !_isMoneyLikeToken(rawTokens[k].ascii) &&
                !const {'nguoi', 'nhau', 'nhe', 'nha', 'cung'}.contains(rawTokens[k].ascii) &&
                _wordOnly.hasMatch(rawTokens[k].ascii)) {
              // Unmatched words in a split list may be names, even when
              // lowercase or folded into a filler word (e.g. Tú → tu).
              participants.add(rawTokens[k].raw);
              consumed.add(k);
            }
          }
        }
      }

      return _RoleAnalysis(
        intent: intent,
        payerNameHint: payerName,
        payerIsCurrentUser: payerIsCurrentUser,
        participantNameHints: participants,
        includeCurrentUserInParticipants: includeCurrentUser,
        splitHint: mismatch ? null : splitHint,
        consumedTokenIndices: consumed,
      );
    }

    // 3. No verb, no split cue, no group, yet person(s) mentioned -> AMBIGUOUS!
    // e.g., "Bình 200k" or "An Bình 200k": cannot tell who owes whom or split mode.
    if (personMentions.isNotEmpty || sawAmbiguousPerson) {
      ambiguities.add(QuickExpenseAmbiguity.ambiguousIntent);
      return _RoleAnalysis(
        intent: QuickExpenseIntent.ambiguous,
        payerNameHint: null,
        payerIsCurrentUser: false,
        participantNameHints: const [],
        includeCurrentUserInParticipants: false,
        splitHint: null,
        consumedTokenIndices: consumedByPersons,
      );
    }

    // 4. Personal expense (clear item/title, no other people/groups/split cues).
    return const _RoleAnalysis(
      intent: QuickExpenseIntent.personalExpense,
      payerNameHint: null,
      payerIsCurrentUser: true,
      participantNameHints: [],
      includeCurrentUserInParticipants: false,
      splitHint: null,
      consumedTokenIndices: {},
    );
  }

  // ---------------------------------------------------------------------------
  // Person & Group matching helpers (Unicode NFC/NFD + collision detection)
  // ---------------------------------------------------------------------------

  _KnownMatch? _matchPersonAt({
    required List<_SurfaceToken> rawTokens,
    required int startIndex,
    required _NameIndex peopleIndex,
    bool allowBackwardSingleToken = false,
  }) {
    if (peopleIndex.isEmpty) return null;

    if (allowBackwardSingleToken) {
      final tok = rawTokens[startIndex];
      final res = peopleIndex.lookup([tok]);
      if (res != null) {
        return _KnownMatch(
          resolvedName: res.resolvedName,
          isAmbiguous: res.isAmbiguous,
          startIndex: startIndex,
          endIndex: startIndex,
        );
      }
      // Try 2-token backward match ("Đức Bình").
      if (startIndex > 0) {
        final pair = [rawTokens[startIndex - 1], tok];
        final pairRes = peopleIndex.lookup(pair);
        if (pairRes != null) {
          return _KnownMatch(
            resolvedName: pairRes.resolvedName,
            isAmbiguous: pairRes.isAmbiguous,
            startIndex: startIndex - 1,
            endIndex: startIndex,
          );
        }
      }
      return null;
    }

    // Try longest forward span first (up to maxTokens in peopleIndex).
    final maxLen = peopleIndex.maxTokenCount.clamp(1, 5);
    for (var len = maxLen; len >= 1; len--) {
      if (startIndex + len > rawTokens.length) continue;
      final slice = rawTokens.sublist(startIndex, startIndex + len);
      // Do not cross money or verb boundaries inside a multi-token candidate.
      if (len > 1 &&
          slice.any((t) =>
              _isMoneyLikeToken(t.ascii) ||
              _lendVerbRegex.hasMatch(t.ascii) ||
              t.ascii == 'chia' ||
              t.ascii == 'nhom')) {
        continue;
      }
      final res = peopleIndex.lookup(slice);
      if (res != null) {
        return _KnownMatch(
          resolvedName: res.resolvedName,
          isAmbiguous: res.isAmbiguous,
          startIndex: startIndex,
          endIndex: startIndex + len - 1,
        );
      }
    }
    return null;
  }

  _KnownMatch? _matchKnownPhraseAt(
    List<_SurfaceToken> rawTokens,
    int startIndex,
    _NameIndex index, {
    bool requireMultiWordOrFullExact = false,
  }) {
    final maxLen = index.maxTokenCount.clamp(1, 6);
    for (var len = maxLen; len >= 1; len--) {
      if (startIndex + len > rawTokens.length) continue;
      if (requireMultiWordOrFullExact && len < 2 && index.maxTokenCount > 1) {
        continue;
      }
      final slice = rawTokens.sublist(startIndex, startIndex + len);
      final res = index.lookupExactOnly(slice);
      if (res != null) {
        return _KnownMatch(
          resolvedName: res.resolvedName,
          isAmbiguous: res.isAmbiguous,
          startIndex: startIndex,
          endIndex: startIndex + len - 1,
        );
      }
    }
    return null;
  }

  bool _isProtectedNonPersonToken(List<_SurfaceToken> tokens, int idx) {
    final tok = tokens[idx];
    final next = idx + 1 < tokens.length ? tokens[idx + 1].ascii : null;
    final prev = idx > 0 ? tokens[idx - 1].ascii : null;

    // Protect "an pho", "tra sua", "binh gas", "chi phi", etc., UNLESS
    // preceded by a strong role cue ("chia", "cho") or followed by a payer verb.
    final nextIsPayerOrLend = next != null &&
        (_payerVerbsSet.contains(next) || _lendVerbRegex.hasMatch(next));
    final prevIsRoleCue =
        prev != null && _roleCueBeforePerson.contains(prev);

    if (nextIsPayerOrLend) return false;
    if (prevIsRoleCue && (tok.startsUppercase || tok.hasDiacritics)) {
      return false;
    }

    final forbiddenNext = _nonPersonFollowingTokens[tok.ascii];
    if (forbiddenNext != null && next != null && forbiddenNext.contains(next)) {
      return true;
    }

    // Accentless "an" at sentence start followed by a non-verb word that isn't
    // another known person or split cue is very likely Vietnamese "ăn ...".
    if (tok.ascii == 'an' && !tok.hasDiacritics && !prevIsRoleCue) {
      if (next == null ||
          (!_payerVerbsSet.contains(next) &&
              !_lendVerbRegex.hasMatch(next) &&
              next != 'chia' &&
              next != 'va' &&
              next != 'voi')) {
        return true;
      }
    }

    return false;
  }

  bool _isStrongGrammaticalPersonToken(List<_SurfaceToken> tokens, int idx) {
    final tok = tokens[idx];
    if (!tok.startsUppercase || tok.ascii.length < 2) return false;
    final isHonorificWord =
        _honorifics.contains(tok.ascii) && !(tok.ascii == 'chi' && !tok.hasDiacritics);
    if (_fillerWords.contains(tok.ascii) ||
        _selfPronouns.contains(tok.ascii) ||
        isHonorificWord ||
        _isMoneyLikeToken(tok.ascii)) {
      return false;
    }
    // Check surrounding role cues:
    final prev = idx > 0 ? tokens[idx - 1].ascii : null;
    final next = idx + 1 < tokens.length ? tokens[idx + 1].ascii : null;
    if (prev != null &&
        (_roleCueBeforePerson.contains(prev) || _honorifics.contains(prev))) {
      return true;
    }
    if (next != null &&
        (_lendVerbRegex.hasMatch(next) || _payerVerbsSet.contains(next))) {
      return true;
    }
    // Also chain after a preceding capitalized participant after "chia" ("chia Bình Chi").
    final splitIdx = _findFirstSplitIndex(tokens, const {});
    if (splitIdx != null && idx > splitIdx) {
      return true;
    }
    return false;
  }

  // ---------------------------------------------------------------------------
  // Clause, title, category & item helpers
  // ---------------------------------------------------------------------------

  int? _findFirstSplitIndex(
    List<_SurfaceToken> tokens,
    Set<int> excluded,
  ) {
    for (var i = 0; i < tokens.length; i++) {
      if (excluded.contains(i)) continue;
      if (tokens[i].ascii == 'chia' || tokens[i].ascii == 'share') {
        return i;
      }
    }
    return null;
  }

  int? _findVerbIndex(List<_SurfaceToken> tokens, RegExp verbRegex) {
    for (var i = 0; i < tokens.length; i++) {
      if (verbRegex.hasMatch(tokens[i].ascii)) {
        return i;
      }
    }
    return null;
  }

  ({int start, int end})? _findVerbPhraseIndex(
    List<_SurfaceToken> tokens,
    RegExp phraseRegex,
  ) {
    for (var i = 0; i < tokens.length; i++) {
      final w = tokens[i].ascii;
      if (i + 2 < tokens.length) {
        final three = '$w ${tokens[i + 1].ascii} ${tokens[i + 2].ascii}';
        if (phraseRegex.hasMatch(three)) return (start: i, end: i + 2);
      }
      if (i + 1 < tokens.length) {
        final two = '$w ${tokens[i + 1].ascii}';
        if (phraseRegex.hasMatch(two)) return (start: i, end: i + 1);
      }
      if (w == 'ung') return (start: i, end: i);
    }
    return null;
  }

  int? _findPayerActionVerbIndex(
    List<_SurfaceToken> tokens,
    Set<int> excluded, {
    int? beforeIndex,
  }) {
    final limit = beforeIndex ?? tokens.length;
    for (var i = 0; i < limit && i < tokens.length; i++) {
      if (excluded.contains(i)) continue;
      if (_payerVerbsSet.contains(tokens[i].ascii)) {
        return i;
      }
    }
    return null;
  }

  bool _hasSelfPronounInRange(List<_SurfaceToken> tokens, int start, int end) {
    for (var i = start; i < end && i < tokens.length; i++) {
      final a = tokens[i].ascii;
      if (_selfPronouns.contains(a)) return true;
      // "anh/chi/em" is a self-pronoun when NOT immediately preceding a name.
      if (_honorifics.contains(a) &&
          (i + 1 >= tokens.length || !tokens[i + 1].startsUppercase)) {
        if (a == 'anh' || a == 'chi' || a == 'em') return true;
      }
    }
    return false;
  }

  bool _hasWordInRange(
    List<_SurfaceToken> tokens,
    String word,
    int start,
    int end,
  ) {
    for (var i = start; i < end && i < tokens.length; i++) {
      if (tokens[i].ascii == word) return true;
    }
    return false;
  }

  int? _findWordIndexBefore(
    List<_SurfaceToken> tokens,
    String word,
    int end,
  ) {
    for (var i = 0; i < end && i < tokens.length; i++) {
      if (tokens[i].ascii == word) return i;
    }
    return null;
  }

  String? _extractTitle({
    required List<_SurfaceToken> rawTokens,
    required Set<int> excludedTokenIndices,
    required List<String> moneyStringsToStrip,
    required bool isLendOrBorrow,
  }) {
    final kept = <String>[];
    for (var i = 0; i < rawTokens.length; i++) {
      if (excludedTokenIndices.contains(i)) continue;
      final tok = rawTokens[i];
      if (_isMoneyLikeToken(tok.ascii)) continue;
      if (_fillerWords.contains(tok.ascii) || _selfPronouns.contains(tok.ascii)) {
        continue;
      }
      // Drop stray standalone numeric quantities only when they belong to
      // explicit multiplier/per-unit money text like "2 ly ... 35k/ly" or "x2".
      if (_isMultiplierOrUnitToken(tok.ascii, moneyStringsToStrip)) {
        continue;
      }
      kept.add(tok.raw);
    }

    if (kept.isEmpty) {
      if (isLendOrBorrow) {
        // Preserve concise loan title from non-money tokens if available.
        final fallbackTokens = <String>[];
        for (final tok in rawTokens) {
          if (_isMoneyLikeToken(tok.ascii)) continue;
          if (tok.ascii == 'cho' && fallbackTokens.isEmpty) continue;
          fallbackTokens.add(tok.raw);
        }
        if (fallbackTokens.isNotEmpty) {
          return _capitalizeFirst(fallbackTokens.join(' '));
        }
      }
      return null;
    }

    // Also trim money fragments that survived punctuation splitting.
    final joined = kept.join(' ').trim();
    if (joined.isEmpty) return null;
    return _capitalizeFirst(joined);
  }

  bool _isMultiplierOrUnitToken(
    String ascii,
    List<String> moneyStringsToStrip,
  ) {
    if (RegExp(r'^x\d+$').hasMatch(ascii)) return true;
    if (RegExp(r'^\d+$').hasMatch(ascii)) {
      for (final ms in moneyStringsToStrip) {
        if (ms.startsWith('$ascii ') || ms.endsWith(' $ascii')) {
          return true;
        }
      }
    }
    return false;
  }

  String _classifyCategoryWithFallback(String? title, String raw) {
    if (title != null && title.isNotEmpty) {
      final fromTitle = _classifyCategory(title);
      if (fromTitle != ItemCategory.uncategorized.jsonValue) {
        return fromTitle;
      }
    }
    return _classifyCategory(raw);
  }

  String _classifyCategory(String text) {
    final external = categoryClassifier?.classify(text);
    if (external != null && !external.isFallback) {
      return external.categoryCode;
    }
    final normalized = ' ${normalizeVietnameseText(text)} ';
    for (final entry in _builtinCategories) {
      if (normalized.contains(' ${entry.phrase} ')) {
        return entry.code;
      }
    }
    return ItemCategory.uncategorized.jsonValue;
  }

  List<QuickExpenseItem> _buildItems({
    required _MoneyOutcome moneyOutcome,
    required String? title,
    required int? totalAmountVnd,
    required QuickExpenseIntent intent,
    required String categoryCode,
  }) {
    if (totalAmountVnd == null || totalAmountVnd <= 0) {
      return const [];
    }
    if (moneyOutcome.additiveItems.isNotEmpty) {
      return [
        for (final draft in moneyOutcome.additiveItems)
          QuickExpenseItem(
            name: _capitalizeFirst(draft.displayName),
            lineTotalVnd: draft.lineTotalVnd,
            quantity: draft.quantity,
            unitPriceVnd: draft.unitPriceVnd,
            categoryCode: _classifyCategory(draft.foldedName),
          ),
      ];
    }
    if (intent == QuickExpenseIntent.lendOrBorrow ||
        intent == QuickExpenseIntent.ambiguous) {
      return const [];
    }
    if (title == null || title.isEmpty) {
      return const [];
    }
    final singleMatch =
        moneyOutcome.matches.length == 1 ? moneyOutcome.matches.first : null;
    return [
      QuickExpenseItem(
        name: title,
        lineTotalVnd: totalAmountVnd,
        quantity: singleMatch?.quantity ?? 1,
        unitPriceVnd: singleMatch?.unitPriceVnd,
        categoryCode: categoryCode,
      ),
    ];
  }

  double _computeConfidence({
    required int? totalAmountVnd,
    required String? title,
    required QuickExpenseIntent intent,
    required String? payerNameHint,
    required bool payerIsCurrentUser,
    required List<String> participantNameHints,
    required String? groupNameHint,
    required String? splitHint,
    required Set<String> ambiguities,
  }) {
    if (ambiguities.contains(QuickExpenseAmbiguity.emptyInput)) return 0.0;

    var score = 0.25;
    if (totalAmountVnd != null && totalAmountVnd > 0) score += 0.35;
    if (title != null && title.isNotEmpty) score += 0.15;
    if (intent != QuickExpenseIntent.unknown &&
        intent != QuickExpenseIntent.ambiguous) {
      score += 0.10;
    }
    if (payerNameHint != null || payerIsCurrentUser) score += 0.05;
    if (participantNameHints.isNotEmpty || groupNameHint != null) {
      score += 0.08;
    }
    if (splitHint != null) score += 0.02;

    if (ambiguities.contains(QuickExpenseAmbiguity.conflictingAmounts) ||
        ambiguities.contains(QuickExpenseAmbiguity.invalidAmount) ||
        ambiguities.contains(QuickExpenseAmbiguity.amountOutOfRange)) {
      score = score.clamp(0.0, 0.35);
    } else if (ambiguities.contains(QuickExpenseAmbiguity.inputTruncated) ||
        ambiguities.contains(QuickExpenseAmbiguity.participantCountMismatch) ||
        ambiguities.contains(QuickExpenseAmbiguity.missingAmount) ||
        ambiguities.contains(QuickExpenseAmbiguity.ambiguousIntent)) {
      score = score.clamp(0.0, 0.45);
    } else if (ambiguities.contains(QuickExpenseAmbiguity.ambiguousPersonMatch) ||
        ambiguities.contains(QuickExpenseAmbiguity.ambiguousGroupMatch)) {
      score = score.clamp(0.0, 0.55);
    } else if (ambiguities.contains(QuickExpenseAmbiguity.missingDescription)) {
      score = score.clamp(0.0, 0.65);
    }

    final clamped = score.clamp(0.0, 1.0);
    return double.parse(clamped.toStringAsFixed(2));
  }

  // ---------------------------------------------------------------------------
  // Unicode-aware folding & tokenization helpers
  // ---------------------------------------------------------------------------

  /// Folds Vietnamese characters (NFC and NFD) to ASCII lowercase while
  /// preserving structural delimiters (`.`, `,`, `+`, `-`, `/`, `:`, `;`, `%`,
  /// `*`, `×`, `₫`) for numeric/money/date parsing.
  static String _foldForMatching(String raw) {
    final buf = StringBuffer();
    String? prevChar;
    for (final rune in raw.toLowerCase().runes) {
      if (rune >= 0x0300 && rune <= 0x036F) continue;
      final ch = String.fromCharCode(rune);
      if (ch == 'đ') {
        final afterDigitOrSpace = prevChar == ' ' ||
            (prevChar != null &&
                prevChar.codeUnitAt(0) >= 48 &&
                prevChar.codeUnitAt(0) <= 57);
        final mapped = afterDigitOrSpace ? '₫' : 'd';
        buf.write(mapped);
        prevChar = mapped;
        continue;
      }
      if (ch == '₫') {
        buf.write('₫');
        prevChar = '₫';
        continue;
      }
      final decomp = _nfcDecomp[ch];
      final out = decomp != null
          ? (decomp.base == 'đ' ? 'd' : decomp.base)
          : ch;
      buf.write(out);
      prevChar = out;
    }
    return buf
        .toString()
        .replaceAll('−', '-')
        .replaceAll('vnd', ' vnd ')
        .replaceAllMapped(RegExp(r'₫([a-z])'), (m) => 'd${m[1]}')
        .replaceAll('₫', ' ₫ ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  static bool _isMoneyLikeToken(String ascii) {
    if (ascii == 'vnd' || ascii == 'k' || ascii == 'tr' || ascii == 'trieu' ||
        ascii == 'cu' || ascii == 'nghin' || ascii == 'ngan' || ascii == 'ty' ||
        ascii == 'ruoi') {
      return true;
    }
    return _numericToken.hasMatch(ascii);
  }

  static final _numericToken = RegExp(
    r'^\d+(?:[.,]?\d+)?(?:ty|trieu|tr|cu|nghin|ngan|ng|k|d|vnd)?$',
  );
  static final _wordOnly = RegExp(r'^[a-z]+$');
  static final _wordRegex = RegExp(r"[^\s,;+:/()!?]+");
  static final _asciiAlphaNum = RegExp(r'^[a-z0-9]$');

  static List<_SurfaceToken> _tokenizeSurface(String raw,
      [Map<String, _SurfaceToken>? cache]) {
    final tokens = <_SurfaceToken>[];
    for (final m in _wordRegex.allMatches(raw)) {
      final segment = m.group(0)!;
      var token = cache?[segment];
      if (token == null) {
        final parsed = _analyzeCanonicalToken(segment);
        if (parsed.ascii.isEmpty) continue;
        token = _SurfaceToken(
          raw: segment,
          ascii: parsed.ascii,
          canonicalKey: parsed.canonicalKey,
          hasDiacritics: parsed.hasDiacritics,
          startsUppercase: parsed.startsUppercase,
        );
        cache?[segment] = token;
      }
      tokens.add(token);
    }
    return tokens;
  }

  static ({
    String ascii,
    String canonicalKey,
    bool hasDiacritics,
    bool startsUppercase,
  }) _analyzeCanonicalToken(String rawWord) {
    final asciiBuf = StringBuffer();
    final keyBuf = StringBuffer();
    var hasDiacritics = false;
    var startsUppercase = false;
    var sawLetterOrDigit = false;

    String? currentBase;
    final currentMarks = <int>[];

    void flushLetter() {
      if (currentBase == null) return;
      asciiBuf.write(currentBase == 'đ' ? 'd' : currentBase);
      keyBuf.write(currentBase);
      if (currentMarks.isNotEmpty) {
        hasDiacritics = true;
        currentMarks.sort();
        for (final mark in currentMarks) {
          keyBuf.write(':${mark.toRadixString(16)}');
        }
      }
      if (currentBase == 'đ') {
        hasDiacritics = true;
      }
      currentBase = null;
      currentMarks.clear();
    }

    for (final rune in rawWord.runes) {
      if (rune >= 0x0300 && rune <= 0x036F) {
        if (currentBase != null) {
          currentMarks.add(rune);
        }
        continue;
      }
      final origCh = String.fromCharCode(rune);
      final lowerCh = origCh.toLowerCase();
      final isUpper = origCh != lowerCh;
      final decomp = _nfcDecomp[lowerCh];
      final base = decomp?.base ?? lowerCh;
      final isAlphaNum = base == 'đ' || _asciiAlphaNum.hasMatch(base);

      if (!isAlphaNum) {
        flushLetter();
        continue;
      }

      if (!sawLetterOrDigit) {
        startsUppercase = isUpper;
        sawLetterOrDigit = true;
      }
      flushLetter();
      currentBase = base;
      if (decomp != null && decomp.marks.isNotEmpty) {
        currentMarks.addAll(decomp.marks);
      }
    }
    flushLetter();

    return (
      ascii: asciiBuf.toString(),
      canonicalKey: keyBuf.toString(),
      hasDiacritics: hasDiacritics,
      startsUppercase: startsUppercase,
    );
  }

  static String _capitalizeFirst(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return trimmed;
    final firstRune = trimmed.runes.first;
    final firstChar = String.fromCharCode(firstRune);
    final rest = trimmed.substring(firstChar.length);
    return '${firstChar.toUpperCase()}$rest';
  }
}

// -----------------------------------------------------------------------------
// Internal supporting structures
// -----------------------------------------------------------------------------

class _SurfaceToken {
  final String raw;
  final String ascii;
  final String canonicalKey;
  final bool hasDiacritics;
  final bool startsUppercase;

  const _SurfaceToken({
    required this.raw,
    required this.ascii,
    required this.canonicalKey,
    required this.hasDiacritics,
    required this.startsUppercase,
  });
}

class _NameEntry {
  final String displayName;
  final List<String> asciiTokens;
  final List<String> canonicalKeys;

  const _NameEntry({
    required this.displayName,
    required this.asciiTokens,
    required this.canonicalKeys,
  });

  bool matchesTokens(List<_SurfaceToken> inputTokens, int offsetInEntry) {
    if (offsetInEntry < 0 ||
        offsetInEntry + inputTokens.length > asciiTokens.length) {
      return false;
    }
    for (var i = 0; i < inputTokens.length; i++) {
      final tok = inputTokens[i];
      if (tok.ascii != asciiTokens[offsetInEntry + i]) return false;
      // Diacritic conflict guard: if input HAS diacritics, they must match
      // the known entry's canonical diacritics ("ăn" != "An", "chị" != "Chi").
      if (tok.hasDiacritics &&
          tok.canonicalKey != canonicalKeys[offsetInEntry + i]) {
        return false;
      }
    }
    return true;
  }
}

class _NameIndex {
  final List<_NameEntry> entries;
  final int maxTokenCount;

  const _NameIndex(this.entries, this.maxTokenCount);

  bool get isEmpty => entries.isEmpty;

  // FE14 can reuse a roster across keystrokes. A weak key keeps the index
  // scoped to that list's lifetime. Compare values too for in-place edits.
  static final _byRoster = Expando<({List<String> names, _NameIndex index})>();

  static bool _sameNames(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  factory _NameIndex.build(
      List<String> rawNames, Map<String, _SurfaceToken> tokenCache) {
    if (rawNames.isEmpty) return const _NameIndex([], 0);
    final previous = _byRoster[rawNames];
    if (previous != null && _sameNames(previous.names, rawNames)) {
      return previous.index;
    }

    final seenNormalized = <String>{};
    final entries = <_NameEntry>[];
    var maxLen = 0;

    for (final raw in rawNames) {
      final trimmed = raw.trim();
      if (trimmed.isEmpty) continue;
      final tokens =
          VietnameseQuickExpenseParser._tokenizeSurface(trimmed, tokenCache);
      if (tokens.isEmpty) continue;
      final fullCanonical = tokens.map((t) => t.canonicalKey).join(' ');
      if (!seenNormalized.add(fullCanonical)) continue;

      if (tokens.length > maxLen) maxLen = tokens.length;
      entries.add(_NameEntry(
        displayName: trimmed,
        asciiTokens: [for (final t in tokens) t.ascii],
        canonicalKeys: [for (final t in tokens) t.canonicalKey],
      ));
    }
    final index = _NameIndex(entries, maxLen);
    _byRoster[rawNames] = (names: List<String>.of(rawNames), index: index);
    return index;
  }

  /// Matches full name, 2-token suffix, or given-name (last token) with
  /// strict collision detection across distinct canonical entries.
  ({String? resolvedName, bool isAmbiguous})? lookup(
    List<_SurfaceToken> inputTokens,
  ) {
    if (inputTokens.isEmpty || entries.isEmpty) return null;

    // 1. Exact full match
    final fullMatches = <String>{};
    for (final entry in entries) {
      if (entry.asciiTokens.length == inputTokens.length &&
          entry.matchesTokens(inputTokens, 0)) {
        fullMatches.add(entry.displayName);
      }
    }
    if (fullMatches.length == 1) {
      return (resolvedName: fullMatches.first, isAmbiguous: false);
    }
    if (fullMatches.length > 1) {
      return (resolvedName: null, isAmbiguous: true);
    }

    // 2. Suffix match (last N tokens, e.g., given name "Bình" or "Đức Bình")
    final suffixMatches = <String>{};
    for (final entry in entries) {
      if (entry.asciiTokens.length > inputTokens.length) {
        final offset = entry.asciiTokens.length - inputTokens.length;
        if (entry.matchesTokens(inputTokens, offset)) {
          suffixMatches.add(entry.displayName);
        }
      }
    }
    if (suffixMatches.length == 1) {
      return (resolvedName: suffixMatches.first, isAmbiguous: false);
    }
    if (suffixMatches.length > 1) {
      return (resolvedName: null, isAmbiguous: true);
    }

    return null;
  }

  /// Exact or prefix-phrase lookup for group names.
  ({String? resolvedName, bool isAmbiguous})? lookupExactOnly(
    List<_SurfaceToken> inputTokens,
  ) {
    if (inputTokens.isEmpty || entries.isEmpty) return null;

    final exactMatches = <String>{};
    for (final entry in entries) {
      if (entry.asciiTokens.length == inputTokens.length &&
          entry.matchesTokens(inputTokens, 0)) {
        exactMatches.add(entry.displayName);
      }
    }
    if (exactMatches.length == 1) {
      return (resolvedName: exactMatches.first, isAmbiguous: false);
    }
    if (exactMatches.length > 1) {
      return (resolvedName: null, isAmbiguous: true);
    }

    final prefixMatches = <String>{};
    for (final entry in entries) {
      if (entry.asciiTokens.length > inputTokens.length &&
          entry.matchesTokens(inputTokens, 0)) {
        prefixMatches.add(entry.displayName);
      }
    }
    if (prefixMatches.length == 1) {
      return (resolvedName: prefixMatches.first, isAmbiguous: false);
    }
    if (prefixMatches.length > 1) {
      return (resolvedName: null, isAmbiguous: true);
    }

    return null;
  }

  List<String> matchPrefixOrContains(String candidate) {
    final norm = normalizeVietnameseText(candidate);
    if (norm.isEmpty) return const [];
    final hits = <String>[];
    for (final entry in entries) {
      final entryAscii = entry.asciiTokens.join(' ');
      if (entryAscii == norm || entryAscii.startsWith('$norm ')) {
        hits.add(entry.displayName);
      }
    }
    return hits;
  }
}

class _MoneyMatch {
  final int start;
  final int end;
  final int amountVnd;
  final int quantity;
  final int? unitPriceVnd;
  final String rawText;
  final String? itemNameHint;

  const _MoneyMatch({
    required this.start,
    required this.end,
    required this.amountVnd,
    required this.quantity,
    this.unitPriceVnd,
    required this.rawText,
    this.itemNameHint,
  });
}

class _AdditiveItemDraft {
  final String foldedName;
  final String displayName;
  final int lineTotalVnd;
  final int quantity;
  final int? unitPriceVnd;

  const _AdditiveItemDraft({
    required this.foldedName,
    required this.displayName,
    required this.lineTotalVnd,
    required this.quantity,
    this.unitPriceVnd,
  });
}

class _MoneyOutcome {
  final int? totalAmountVnd;
  final List<_MoneyMatch> matches;
  final List<_AdditiveItemDraft> additiveItems;
  final List<String> matchedTexts;
  final bool hasPercentOrRatioCue;

  const _MoneyOutcome({
    required this.totalAmountVnd,
    required this.matches,
    required this.additiveItems,
    required this.matchedTexts,
    required this.hasPercentOrRatioCue,
  });
}

class _GroupExtraction {
  final String? groupNameHint;
  final Set<int> consumedTokenIndices;

  const _GroupExtraction(this.groupNameHint, this.consumedTokenIndices);
}

class _KnownMatch {
  final String? resolvedName;
  final bool isAmbiguous;
  final int startIndex;
  final int endIndex;

  const _KnownMatch({
    required this.resolvedName,
    required this.isAmbiguous,
    required this.startIndex,
    required this.endIndex,
  });
}

class _PersonMention {
  final String name;
  final int startIndex;
  final int endIndex;

  const _PersonMention({
    required this.name,
    required this.startIndex,
    required this.endIndex,
  });
}

class _RoleAnalysis {
  final QuickExpenseIntent intent;
  final String? payerNameHint;
  final bool payerIsCurrentUser;
  final List<String> participantNameHints;
  final bool includeCurrentUserInParticipants;
  final String? splitHint;
  final Set<int> consumedTokenIndices;

  const _RoleAnalysis({
    required this.intent,
    required this.payerNameHint,
    required this.payerIsCurrentUser,
    required this.participantNameHints,
    required this.includeCurrentUserInParticipants,
    required this.splitHint,
    required this.consumedTokenIndices,
  });
}
