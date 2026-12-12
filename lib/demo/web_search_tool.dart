import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'devfest_timetable_catalog.dart';

/// Executes a real-time web / `pub.dev` search and returns concise JSON results
/// shaped for small local models (`gemma-4-e2b-it`) via ADK [FunctionTool].
///
/// Order when [allowNetwork] is `true`:
/// 1. Tavily Search API (when [tavilyApiKey] is provided)
/// 2. Live `pub.dev` package lookup when query mentions `adk_dart` / `flutter_adk` / `adk_mcp` / `pub.dev`
/// 3. DuckDuckGo Instant Answer + Korean Wikipedia OpenSearch fallback
/// 4. Deterministic curated local fallback if offline or network times out
Future<Map<String, Object?>> executeWebSearch(
  String query, {
  bool allowNetwork = true,
  Duration timeout = const Duration(seconds: 5),
  String tavilyApiKey = '',
}) async {
  final q = query.trim();
  if (q.isEmpty) {
    return _curatedFallbackSearch('adk_dart');
  }

  if (isDevfestTimetableQuery(q)) {
    return buildDevfestWebSearchPayload(q);
  }

  if (!allowNetwork) {
    return _curatedFallbackSearch(q);
  }

  final key = tavilyApiKey.trim();
  if (key.isNotEmpty) {
    try {
      final tavily = await _searchTavily(q, key, timeout);
      if (tavily != null) return tavily;
    } catch (_) {}
  }

  final lower = q.toLowerCase();
  if (lower.contains('adk_dart') ||
      lower.contains('flutter_adk') ||
      lower.contains('adk_mcp') ||
      lower.contains('adk_litertlm') ||
      lower.contains('pub.dev') ||
      lower.contains('패키지') ||
      lower.contains('릴리즈') ||
      lower.contains('flutter')) {
    try {
      final pubRes = await _searchPubDev(q, timeout);
      if (pubRes != null) return pubRes;
    } catch (_) {}
  }

  try {
    final ddgRes = await _searchDuckDuckGo(q, timeout);
    if (ddgRes != null) return ddgRes;
  } catch (_) {}

  try {
    final newsRes = await _searchGoogleNewsRss(q, timeout);
    if (newsRes != null) return newsRes;
  } catch (_) {}

  try {
    final wikiRes = await _searchWikipedia(q, timeout);
    if (wikiRes != null) return wikiRes;
  } catch (_) {}

  return _curatedFallbackSearch(q);
}

Future<Map<String, Object?>?> _searchTavily(
  String query,
  String apiKey,
  Duration timeout,
) async {
  final res = await http
      .post(
        Uri.parse('https://api.tavily.com/search'),
        headers: const <String, String>{'Content-Type': 'application/json'},
        body: jsonEncode(<String, Object?>{
          'api_key': apiKey,
          'query': query,
          'max_results': 3,
          'search_depth': 'basic',
        }),
      )
      .timeout(timeout);
  if (res.statusCode < 200 || res.statusCode >= 300) return null;
  final decoded = jsonDecode(res.body) as Map<String, Object?>;
  final rawResults = decoded['results'] as List<Object?>?;
  if (rawResults == null || rawResults.isEmpty) return null;

  final results = <Map<String, String>>[];
  for (final item in rawResults.take(3)) {
    if (item is! Map<String, Object?>) continue;
    final title = (item['title'] as String? ?? '').trim();
    final content = (item['content'] as String? ?? '').trim();
    final url = (item['url'] as String? ?? '').trim();
    if (title.isEmpty && content.isEmpty) continue;
    results.add(<String, String>{
      'title': title.isEmpty ? url : title,
      'snippet': _clipSnippet(content, 220),
      'url': url,
    });
  }
  if (results.isEmpty) return null;
  return <String, Object?>{
    'query': query,
    'source': 'tavily_live',
    'results': results,
  };
}

Future<Map<String, Object?>?> _searchPubDev(
  String query,
  Duration timeout,
) async {
  final results = <Map<String, String>>[];
  final lower = query.toLowerCase();
  final targetPkg = lower.contains('flutter_adk')
      ? 'flutter_adk'
      : lower.contains('adk_mcp')
      ? 'adk_mcp'
      : 'adk_dart';

  if (lower.contains('adk')) {
    final pkgRes = await http
        .get(Uri.parse('https://pub.dev/api/packages/$targetPkg'))
        .timeout(timeout);
    if (pkgRes.statusCode == 200) {
      final decoded = jsonDecode(pkgRes.body) as Map<String, Object?>;
      final latest = decoded['latest'] as Map<String, Object?>?;
      final pubspec = latest?['pubspec'] as Map<String, Object?>?;
      final version = (latest?['version'] as String? ?? '').trim();
      final published = (latest?['published'] as String? ?? '').trim();
      final desc = (pubspec?['description'] as String? ?? '').trim();
      final datePart = published.length >= 10
          ? published.substring(0, 10)
          : published;
      final capabilityHint = switch (targetPkg) {
        'flutter_adk' =>
          'Flutter UI 위젯 43종(AdkChatView · AdkDevStudioView · AdkWorkflowGraphView), 컨트롤러 7개, Web/WASM 호환 adk_core, adk_litertlm 온디바이스 추론 지원.',
        'adk_mcp' =>
          '순수 Dart MCP(Model Context Protocol) 클라이언트·서버 구현체. Streamable HTTP와 Stdio 트랜스포트로 McpToolset 연동.',
        _ =>
          'Google ADK(adk-python 2.16.1) 스펙을 순수 Dart로 포팅한 AI 에이전트 프레임워크. Agent · FunctionTool · Session/State/Memory · Runner(Stream<Event>) · ADK 2.0 Workflow(DAG) · MCP · A2A · adk eval(18종 메트릭) · adk web 지원.',
      };
      results.add(<String, String>{
        'title': '$targetPkg v$version (pub.dev · $datePart)',
        'snippet': _clipSnippet('$desc $capabilityHint', 360),
        'url': 'https://pub.dev/packages/$targetPkg',
      });
    }

    if (targetPkg == 'adk_dart') {
      try {
        final flutterAdkRes = await http
            .get(Uri.parse('https://pub.dev/api/packages/flutter_adk'))
            .timeout(timeout);
        if (flutterAdkRes.statusCode == 200) {
          final decoded =
              jsonDecode(flutterAdkRes.body) as Map<String, Object?>;
          final latest = decoded['latest'] as Map<String, Object?>?;
          final version = (latest?['version'] as String? ?? '').trim();
          final published = (latest?['published'] as String? ?? '').trim();
          final datePart = published.length >= 10
              ? published.substring(0, 10)
              : published;
          results.add(<String, String>{
            'title': 'flutter_adk v$version (pub.dev · $datePart)',
            'snippet': _clipSnippet(
              'adk_dart 기반 Flutter 통합 패키지. AdkChatView 등 위젯 43종, 컨트롤러 7개, Web/WASM 호환 adk_core, adk_litertlm 온디바이스 Gemma 4 지원.',
              360,
            ),
            'url': 'https://pub.dev/packages/flutter_adk',
          });
        }
      } catch (_) {}
    }
  }

  if (lower.contains('flutter') || lower.contains('릴리즈')) {
    results.add(const <String, String>{
      'title': 'Flutter 3.x (Impeller 3D · WebAssembly(WASM) · 단일 Dart 코드베이스)',
      'snippet':
          '모바일·macOS 데스크톱·WebAssembly(WASM) 타깃을 단일 Dart 코드베이스로 지원하며 Impeller GPU 렌더링과 flutter_adk 에이전트 UI 통합을 제공합니다.',
      'url': 'https://docs.flutter.dev/release/whats-new',
    });
  }

  final searchTerm = lower.contains('flutter') && !lower.contains('adk')
      ? 'flutter_adk'
      : lower.contains('adk')
      ? 'adk_dart'
      : query;
  final searchRes = await http
      .get(
        Uri.https('pub.dev', '/api/search', <String, String>{'q': searchTerm}),
      )
      .timeout(timeout);
  if (searchRes.statusCode == 200) {
    final decoded = jsonDecode(searchRes.body) as Map<String, Object?>;
    final packages = decoded['packages'] as List<Object?>?;
    if (packages != null) {
      for (final p in packages.take(3)) {
        if (p is! Map<String, Object?>) continue;
        final name = (p['package'] as String? ?? '').trim();
        if (name.isEmpty ||
            results.any((r) => r['title']?.startsWith('$name ') == true)) {
          continue;
        }
        results.add(<String, String>{
          'title': '$name (pub.dev 검색 결과)',
          'snippet': 'Dart / Flutter 공식 패키지 레지스트리 검색 결과입니다.',
          'url': 'https://pub.dev/packages/$name',
        });
        if (results.length >= 3) break;
      }
    }
  }

  if (results.isEmpty) return null;
  return <String, Object?>{
    'query': query,
    'source': 'pub_dev_live',
    'results': results,
  };
}

Future<Map<String, Object?>?> _searchDuckDuckGo(
  String query,
  Duration timeout,
) async {
  final uri = Uri.https('api.duckduckgo.com', '/', <String, String>{
    'q': query,
    'format': 'json',
    'no_html': '1',
    'skip_disambig': '1',
  });
  final res = await http.get(uri).timeout(timeout);
  if (res.statusCode < 200 || res.statusCode >= 300) return null;
  final decoded = jsonDecode(res.body) as Map<String, Object?>;
  final results = <Map<String, String>>[];

  final absText = (decoded['AbstractText'] as String? ?? '').trim();
  final absUrl = (decoded['AbstractURL'] as String? ?? '').trim();
  final heading = (decoded['Heading'] as String? ?? '').trim();
  if (absText.isNotEmpty) {
    results.add(<String, String>{
      'title': heading.isEmpty ? query : heading,
      'snippet': _clipSnippet(absText, 220),
      'url': absUrl.isEmpty ? 'https://duckduckgo.com/?q=${Uri.encodeQueryComponent(query)}' : absUrl,
    });
  }

  final topics = decoded['RelatedTopics'] as List<Object?>?;
  if (topics != null) {
    for (final t in topics) {
      if (results.length >= 3) break;
      if (t is! Map<String, Object?>) continue;
      final text = (t['Text'] as String? ?? '').trim();
      final firstUrl = (t['FirstURL'] as String? ?? '').trim();
      if (text.isEmpty) continue;
      results.add(<String, String>{
        'title': text.split(' - ').first.trim(),
        'snippet': _clipSnippet(text, 220),
        'url': firstUrl,
      });
    }
  }

  if (results.isEmpty) return null;
  return <String, Object?>{
    'query': query,
    'source': 'duckduckgo_live',
    'results': results,
  };
}

Future<Map<String, Object?>?> _searchGoogleNewsRss(
  String query,
  Duration timeout,
) async {
  final uri = Uri.https('news.google.com', '/rss/search', <String, String>{
    'q': query,
    'hl': 'ko',
    'gl': 'KR',
    'ceid': 'KR:ko',
  });
  final res = await http.get(uri).timeout(timeout);
  if (res.statusCode < 200 || res.statusCode >= 300) return null;

  final itemPattern = RegExp(r'<item>(.*?)</item>', dotAll: true);
  final titlePattern = RegExp(r'<title>(.*?)</title>', dotAll: true);
  final linkPattern = RegExp(r'<link>(.*?)</link>', dotAll: true);
  final sourcePattern = RegExp(r'<source[^>]*>(.*?)</source>', dotAll: true);

  final results = <Map<String, String>>[];
  for (final match in itemPattern.allMatches(res.body)) {
    if (results.length >= 3) break;
    final itemXml = match.group(1) ?? '';
    final rawTitle = _unescapeXml(titlePattern.firstMatch(itemXml)?.group(1) ?? '');
    final rawLink = _unescapeXml(linkPattern.firstMatch(itemXml)?.group(1) ?? '');
    final rawSource = _unescapeXml(sourcePattern.firstMatch(itemXml)?.group(1) ?? '');
    if (rawTitle.isEmpty) continue;
    results.add(<String, String>{
      'title': rawTitle,
      'snippet': rawSource.isEmpty
          ? 'Google 뉴스 실시간 검색 결과입니다.'
          : '출처: $rawSource (Google 뉴스 실시간 검색)',
      'url': rawLink,
    });
  }
  if (results.isEmpty) return null;
  return <String, Object?>{
    'query': query,
    'source': 'google_news_live',
    'results': results,
  };
}

String _unescapeXml(String input) {
  return input
      .replaceAll('<![CDATA[', '')
      .replaceAll(']]>', '')
      .replaceAll('&amp;', '&')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll('&apos;', "'")
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

Future<Map<String, Object?>?> _searchWikipedia(
  String query,
  Duration timeout,
) async {
  final uri = Uri.https('ko.wikipedia.org', '/w/api.php', <String, String>{
    'action': 'opensearch',
    'search': query,
    'limit': '3',
    'format': 'json',
  });
  final res = await http.get(uri).timeout(timeout);
  if (res.statusCode != 200) return null;
  final decoded = jsonDecode(res.body);
  if (decoded is! List || decoded.length < 4) return null;
  final titles = decoded[1] as List<Object?>;
  final descs = decoded[2] as List<Object?>;
  final urls = decoded[3] as List<Object?>;
  final results = <Map<String, String>>[];
  for (var i = 0; i < titles.length && i < 3; i++) {
    final title = titles[i]?.toString().trim() ?? '';
    final desc = i < descs.length ? descs[i]?.toString().trim() ?? '' : '';
    final url = i < urls.length ? urls[i]?.toString().trim() ?? '' : '';
    if (title.isEmpty) continue;
    results.add(<String, String>{
      'title': title,
      'snippet': _clipSnippet(desc.isEmpty ? '$title 백과 문서' : desc, 220),
      'url': url,
    });
  }
  if (results.isEmpty) return null;
  return <String, Object?>{
    'query': query,
    'source': 'wikipedia_live',
    'results': results,
  };
}

Map<String, Object?> _curatedFallbackSearch(String query) {
  if (isDevfestTimetableQuery(query)) {
    return buildDevfestWebSearchPayload(query);
  }
  final lower = query.toLowerCase();
  if (lower.contains('gemma') || lower.contains('lm studio') || lower.contains('ollama')) {
    return <String, Object?>{
      'query': query,
      'source': 'local_cache',
      'results': const <Map<String, String>>[
        <String, String>{
          'title': 'Gemma 4 · LM Studio 로컬 OpenAI API 가이드',
          'snippet':
              'LM Studio는 http://localhost:1234/v1 에서 OpenAI Chat Completions 규격을 제공하며 google/gemma-4-e2b-it 툴 호출을 로컬에서 실행할 수 있습니다.',
          'url': 'https://lmstudio.ai/docs',
        },
        <String, String>{
          'title': 'adk_dart LiteLlm 모델 어댑터',
          'snippet':
              'LiteLlm(model: "google/gemma-4-e2b-it", baseUrl: "http://localhost:1234/v1")로 Gemini와 동일한 Agent · FunctionTool · Runner 루프를 유지합니다.',
          'url': 'https://github.com/adk-labs/adk_dart',
        },
      ],
    };
  }

  if (lower.contains('adk') ||
      lower.contains('flutter') ||
      lower.contains('dart') ||
      lower.contains('pub.dev') ||
      lower.contains('패키지') ||
      lower.contains('릴리즈')) {
    return <String, Object?>{
      'query': query,
      'source': 'local_cache',
      'results': <Map<String, String>>[
        const <String, String>{
          'title': 'adk_dart & flutter_adk (pub.dev)',
          'snippet':
              'Google ADK 스펙 기반 Dart/Flutter AI 에이전트 프레임워크. Agent, FunctionTool, Runner, ADK 2.0 Workflow DAG, MCP/A2A 연동을 제공합니다.',
          'url': 'https://pub.dev/packages/adk_dart',
        },
        const <String, String>{
          'title': 'Flutter 3.x + Web/WASM · Impeller 3D',
          'snippet':
              '단일 Dart 코드베이스로 macOS, 모바일, Web/WASM 환경을 모두 지원하며 flutter_adk 채팅/워크플로우 위젯을 제공합니다.',
          'url': 'https://docs.flutter.dev/release/whats-new',
        },
        <String, String>{
          'title': 'GDG DevFest 2026 인천 · AI Agent 트랙',
          'snippet':
              '질의("$query")에 맞춰 로컬 Gemma 4 에이전트가 FunctionTool 검색 결과를 취합했습니다.',
          'url': 'https://gdg.community.dev/',
        },
      ],
    };
  }

  return <String, Object?>{
    'query': query,
    'source': 'local_cache',
    'results': <Map<String, String>>[
      <String, String>{
        'title': '"$query" 실시간 검색 결과 안내',
        'snippet':
            '현재 오프라인 폴백 모드이거나 실시간 검색 API 응답이 비어 있습니다. TAVILY_API_KEY 설정 또는 네트워크 연결 시 실시간 장소·웹 검색 결과가 표시됩니다.',
        'url': 'https://duckduckgo.com/?q=${Uri.encodeQueryComponent(query)}',
      },
    ],
  };
}

String _clipSnippet(String text, int maxChars) {
  final compact = text.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (compact.length <= maxChars) return compact;
  return '${compact.substring(0, maxChars - 3)}...';
}

/// Formats a `web_search` tool JSON map as crisp Korean Markdown.
String formatWebSearchMarkdown(Map<String, Object?> data) {
  final query = (data['query'] as String? ?? '').trim();
  final source = (data['source'] as String? ?? 'web_search').trim();
  final rawResults = data['results'] as List<Object?>? ?? const <Object?>[];
  final sourceLabel = switch (source) {
    'tavily_live' => 'Tavily 실시간 검색',
    'pub_dev_live' => 'pub.dev 실시간 API 조회',
    'duckduckgo_live' => 'DuckDuckGo 실시간 검색',
    'google_news_live' => 'Google 뉴스 실시간 검색',
    'wikipedia_live' => 'Wikipedia 실시간 검색',
    _ => '오프라인 캐시(네트워크 폴백)',
  };

  final buf = StringBuffer()
    ..writeln('### 웹 검색 기반 로컬 Gemma 4 요약')
    ..writeln('- **검색 질의**: `$query`')
    ..writeln('- **조회 소스**: $sourceLabel')
    ..writeln();

  var idx = 1;
  for (final item in rawResults) {
    if (item is! Map) continue;
    final title = (item['title'] ?? '').toString().trim();
    final snippet = (item['snippet'] ?? '').toString().trim();
    final url = (item['url'] ?? '').toString().trim();
    if (title.isEmpty && snippet.isEmpty) continue;
    buf.writeln('$idx. **$title**');
    if (snippet.isNotEmpty) {
      buf.writeln('   - $snippet');
    }
    if (url.isNotEmpty) {
      buf.writeln('   - `$url`');
    }
    idx++;
  }

  return buf.toString().trim();
}
