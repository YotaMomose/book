import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../../../core/constants/app_constants.dart';
import '../../../shared/domain/book.dart';
import 'builtin_books_catalog.dart';

/// 書籍情報APIサービス
/// 内蔵スマートカタログ + 国立国会図書館サーチ（NDL API） + openBD + Google Books をハイブリッド統合
class BookApiService {
  final http.Client _client;

  BookApiService({http.Client? client}) : _client = client ?? http.Client();

  /// ISBNコードによる書籍検索（内蔵カタログ → openBD → Google Books直接URL補完）
  Future<Book?> fetchBookByIsbn(String rawIsbn) async {
    final isbn = _cleanIsbn(rawIsbn);
    if (isbn.isEmpty) return null;

    // 0. 内蔵カタログに存在するか確認（0ms即答）
    final builtinMatch = BuiltinBooksCatalog.books.where((b) => b.isbn == isbn).firstOrNull;
    if (builtinMatch != null) {
      return builtinMatch;
    }

    // 1. openBD を優先検索
    try {
      final openBdBook = await _fetchFromOpenBd(isbn);
      if (openBdBook != null) {
        if (openBdBook.thumbnailUrl != null && openBdBook.thumbnailUrl!.trim().isNotEmpty) {
          return openBdBook;
        }
        return openBdBook.copyWith(
          thumbnailUrl: AppConstants.getDirectCoverUrlByIsbn(isbn),
        );
      }
    } catch (e) {
      debugPrint('openBD fetch error: $e');
    }

    // 2. Google Books API または直接URLによるフォールバック
    try {
      final googleBook = await _fetchFromGoogleBooks('isbn:$isbn');
      if (googleBook != null) {
        if (googleBook.thumbnailUrl == null || googleBook.thumbnailUrl!.isEmpty) {
          return googleBook.copyWith(
            thumbnailUrl: AppConstants.getDirectCoverUrlByIsbn(isbn),
          );
        }
        return googleBook;
      }
    } catch (e) {
      debugPrint('Google Books fetch error: $e');
    }

    // 3. どちらのAPIでも見つからない場合でも、有効な日本の書籍ISBNであれば直接書影URL付きで生成
    if (isValidJapaneseBookIsbn(isbn)) {
      return Book(
        id: isbn,
        isbn: isbn,
        title: 'ISBN: $isbn',
        author: '著者情報取得中',
        thumbnailUrl: AppConstants.getDirectCoverUrlByIsbn(isbn),
      );
    }

    return null;
  }

  /// タイトル・著者名・キーワードによる書籍検索
  /// 1. 内蔵カタログ検索（即時ヒット・オフライン対応）
  /// 2. NDL Search API（タイトル・著者名ピンポイント検索）
  /// 3. 重複を除去してマージ返却
  Future<List<Book>> searchBooksByKeyword(String keyword) async {
    final query = keyword.trim();
    if (query.isEmpty) return [];

    final results = <Book>[];
    final seenIds = <String>{};

    void addUnique(Book book) {
      final key = book.isbn ?? book.title;
      if (!seenIds.contains(key)) {
        seenIds.add(key);
        results.add(book);
      }
    }

    // 1. まず内蔵カタログから検索（夏目漱石、村上春樹、太宰治、東野圭吾など主要名作が0msで即時返却）
    final builtinResults = BuiltinBooksCatalog.search(query);
    for (final b in builtinResults) {
      addUnique(b);
    }

    // 2. Google Books API（APIキー設定済みのため高速・高精度・書影付き）
    try {
      final googleFuture = _searchFromGoogleBooks(query);
      final googleResults = await googleFuture.timeout(const Duration(seconds: 4), onTimeout: () => []);
      for (final b in googleResults) {
        addUnique(b);
      }
    } catch (e) {
      debugPrint('Google Books search error: $e');
    }

    // 3. 国立国会図書館サーチ（NDL）からの補完（結果が少ない場合やGoogle Books未ヒット時）
    if (results.length < 10) {
      try {
        final ndlFuture = _searchFromNdlFast(query);
        final ndlResults = await ndlFuture.timeout(const Duration(seconds: 4), onTimeout: () => []);
        for (final b in ndlResults) {
          addUnique(b);
        }
      } catch (e) {
        debugPrint('NDL search error: $e');
      }
    }

    return results;
  }

  /// 国立国会図書館サーチ（NDL）の高速ピンポイント検索（title & creator並行）
  Future<List<Book>> _searchFromNdlFast(String query) async {
    final results = <Book>[];

    // title と creator の両方で並行リクエスト
    final futures = <Future<http.Response>>[
      _client.get(
        Uri.parse('${AppConstants.ndlSearchOpenSearchUrl}?title=${Uri.encodeQueryComponent(query)}&cnt=15'),
        headers: {'User-Agent': 'Mozilla/5.0 (compatible; BookSerendipityApp/1.0)'},
      ),
      _client.get(
        Uri.parse('${AppConstants.ndlSearchOpenSearchUrl}?creator=${Uri.encodeQueryComponent(query)}&cnt=15'),
        headers: {'User-Agent': 'Mozilla/5.0 (compatible; BookSerendipityApp/1.0)'},
      ),
    ];

    try {
      final responses = await Future.wait(futures);
      for (final resp in responses) {
        if (resp.statusCode == 200) {
          final xmlString = utf8.decode(resp.bodyBytes);
          final parsed = _parseNdlOpenSearchXml(xmlString);
          results.addAll(parsed);
        }
      }
    } catch (e) {
      debugPrint('_searchFromNdlFast error: $e');
    }

    return results;
  }

  /// NDL RSS/XML から書籍リストを抽出
  List<Book> _parseNdlOpenSearchXml(String xml) {
    final books = <Book>[];
    final itemRegex = RegExp(r'<item>([\s\S]*?)<\/item>');
    final matches = itemRegex.allMatches(xml);

    for (final match in matches) {
      final itemContent = match.group(1) ?? '';

      // タイトル抽出
      final titleMatch = RegExp(r'<title>(.*?)<\/title>').firstMatch(itemContent);
      var title = _cleanXmlText(titleMatch?.group(1) ?? '');
      if (title.isEmpty) continue;

      if (title.contains(' : ')) {
        final parts = title.split(' : ');
        title = parts.first.trim();
      }

      // 著者名抽出
      final creatorMatch = RegExp(r'<dc:creator>(.*?)<\/dc:creator>').firstMatch(itemContent);
      var author = _cleanXmlText(creatorMatch?.group(1) ?? '');
      if (author.isEmpty) {
        final authorMatch = RegExp(r'<author>(.*?)<\/author>').firstMatch(itemContent);
        author = _cleanXmlText(authorMatch?.group(1) ?? '');
      }
      if (author.isEmpty) author = '著者不明';
      author = author.replaceAll(', ', ' ').replaceAll(',', ' ');

      // 出版社抽出
      final publisherMatch = RegExp(r'<dc:publisher>(.*?)<\/dc:publisher>').firstMatch(itemContent);
      final publisher = _cleanXmlText(publisherMatch?.group(1) ?? '');

      // 出版年抽出
      final dateMatch = RegExp(r'<dc:date[^>]*>(.*?)<\/dc:date>').firstMatch(itemContent);
      final pubDate = _cleanXmlText(dateMatch?.group(1) ?? '');

      // ISBN抽出
      final isbnMatch = RegExp(r'<dc:identifier[^>]*ISBN[^>]*>(.*?)<\/dc:identifier>').firstMatch(itemContent);
      var isbn = _cleanXmlText(isbnMatch?.group(1) ?? '');
      isbn = isbn.replaceAll(RegExp(r'[\s\-]'), '');

      // 表紙画像URL（ISBNがあれば直接URLを生成）
      String? thumbnailUrl;
      if (isbn.isNotEmpty) {
        thumbnailUrl = AppConstants.getDirectCoverUrlByIsbn(isbn);
      }

      books.add(Book(
        id: isbn.isNotEmpty ? isbn : 'ndl_${DateTime.now().millisecondsSinceEpoch}_${books.length}',
        title: title,
        author: author,
        publisher: publisher.isNotEmpty ? publisher : null,
        publishedDate: pubDate.isNotEmpty ? pubDate : null,
        isbn: isbn.isNotEmpty ? isbn : null,
        thumbnailUrl: thumbnailUrl,
      ));
    }

    return books;
  }

  String _cleanXmlText(String text) {
    var cleaned = text.trim();
    if (cleaned.startsWith('<![CDATA[') && cleaned.endsWith(']]>')) {
      cleaned = cleaned.substring(9, cleaned.length - 3);
    }
    return cleaned
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&apos;', "'")
        .trim();
  }

  /// Google Books API からの検索
  Future<List<Book>> _searchFromGoogleBooks(String query) async {
    var urlStr = '${AppConstants.googleBooksApiUrl}?q=${Uri.encodeQueryComponent(query)}&maxResults=20&langRestrict=ja';
    if (AppConstants.googleBooksApiKey.isNotEmpty) {
      urlStr += '&key=${AppConstants.googleBooksApiKey}';
    }

    final response = await _client.get(
      Uri.parse(urlStr),
      headers: {'User-Agent': 'Mozilla/5.0 (compatible; BookSerendipityApp/1.0)'},
    ).timeout(const Duration(seconds: 3));

    if (response.statusCode == 200) {
      final data = json.decode(response.body) as Map<String, dynamic>;
      final items = data['items'] as List<dynamic>?;
      if (items == null) return [];

      return items.map((item) {
        final volumeInfo = item['volumeInfo'] as Map<String, dynamic>? ?? {};
        return _parseGoogleBooksVolume(volumeInfo, item['id'] as String?);
      }).toList();
    }
    return [];
  }

  /// openBD API からの取得
  Future<Book?> _fetchFromOpenBd(String isbn) async {
    final uri = Uri.parse('${AppConstants.openBdBareUrl}?isbn=$isbn');
    final response = await _client.get(uri);

    if (response.statusCode == 200) {
      final list = json.decode(response.body) as List<dynamic>?;
      if (list == null || list.isEmpty || list.first == null) return null;

      final item = list.first as Map<String, dynamic>;
      final summary = item['summary'] as Map<String, dynamic>? ?? {};

      final title = summary['title'] as String? ?? '';
      final author = summary['author'] as String? ?? '';
      final publisher = summary['publisher'] as String?;
      final pubdate = summary['pubdate'] as String?;
      final cover = summary['cover'] as String?;

      if (title.isEmpty) return null;

      return Book(
        id: isbn,
        isbn: isbn,
        title: title,
        author: author.isEmpty ? '著者不明' : author,
        publisher: publisher,
        publishedDate: pubdate,
        thumbnailUrl: (cover != null && cover.trim().isNotEmpty) ? cover : null,
      );
    }
    return null;
  }

  /// Google Books API からの1件取得
  Future<Book?> _fetchFromGoogleBooks(String query) async {
    var urlStr = '${AppConstants.googleBooksApiUrl}?q=${Uri.encodeQueryComponent(query)}&maxResults=1&langRestrict=ja';
    if (AppConstants.googleBooksApiKey.isNotEmpty) {
      urlStr += '&key=${AppConstants.googleBooksApiKey}';
    }

    final response = await _client.get(
      Uri.parse(urlStr),
      headers: {'User-Agent': 'Mozilla/5.0 (compatible; BookSerendipityApp/1.0)'},
    ).timeout(const Duration(seconds: 3));

    if (response.statusCode == 200) {
      final data = json.decode(response.body) as Map<String, dynamic>;
      final items = data['items'] as List<dynamic>?;
      if (items == null || items.isEmpty) return null;

      final first = items.first as Map<String, dynamic>;
      final volumeInfo = first['volumeInfo'] as Map<String, dynamic>? ?? {};
      return _parseGoogleBooksVolume(volumeInfo, first['id'] as String?);
    }
    return null;
  }

  Book _parseGoogleBooksVolume(Map<String, dynamic> v, String? id) {
    final title = v['title'] as String? ?? 'タイトル不明';
    final authors = (v['authors'] as List<dynamic>?)?.map((e) => e.toString()).toList();
    final authorStr = authors != null && authors.isNotEmpty ? authors.join(', ') : '著者不明';
    final publisher = v['publisher'] as String?;
    final publishedDate = v['publishedDate'] as String?;
    final description = v['description'] as String?;

    String? isbn;
    final identifiers = v['industryIdentifiers'] as List<dynamic>?;
    if (identifiers != null) {
      for (final ident in identifiers) {
        final type = ident['type'] as String?;
        final val = ident['identifier'] as String?;
        if (type == 'ISBN_13') {
          isbn = val;
          break;
        } else if (type == 'ISBN_10' && isbn == null) {
          isbn = val;
        }
      }
    }

    final imageLinks = v['imageLinks'] as Map<String, dynamic>?;
    String? thumb = imageLinks?['thumbnail'] as String? ?? imageLinks?['smallThumbnail'] as String?;
    if (thumb != null && thumb.isNotEmpty) {
      if (thumb.startsWith('http://')) {
        thumb = thumb.replaceFirst('http://', 'https://');
      }
      thumb = thumb.replaceAll('&edge=curl', '');
    } else if (isbn != null) {
      thumb = AppConstants.getDirectCoverUrlByIsbn(isbn);
    }

    return Book(
      id: isbn ?? id ?? DateTime.now().millisecondsSinceEpoch.toString(),
      isbn: isbn,
      title: title,
      author: authorStr,
      publisher: publisher,
      publishedDate: publishedDate,
      thumbnailUrl: thumb,
      description: description,
    );
  }

  static String _cleanIsbn(String raw) {
    return raw.replaceAll(RegExp(r'[\s\-]'), '').trim();
  }

  static bool isValidJapaneseBookIsbn(String code) {
    final cleaned = _cleanIsbn(code);
    return cleaned.length == 13 && (cleaned.startsWith('978') || cleaned.startsWith('979'));
  }
}
