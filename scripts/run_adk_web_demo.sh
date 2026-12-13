#!/usr/bin/env bash
set -euo pipefail

export PATH="$HOME/.pub-cache/bin:$PATH"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

load_presentation_env() {
  local env_file line key value is_local
  for env_file in "$REPO_ROOT/.env" "$REPO_ROOT/.env.local"; do
    [[ -f "$env_file" ]] || continue
    is_local=0
    [[ "$env_file" == *.env.local ]] && is_local=1
    while IFS= read -r line || [[ -n "$line" ]]; do
      line="${line#"${line%%[![:space:]]*}"}"
      [[ -z "$line" || "$line" == \#* ]] && continue
      line="${line#export }"
      [[ "$line" == *=* ]] || continue
      key="${line%%=*}"
      key="${key%"${key##*[![:space:]]}"}"
      value="${line#*=}"
      value="${value#"${value%%[![:space:]]*}"}"
      value="${value%"${value##*[![:space:]]}"}"
      if [[ "$value" == \"*\" && "$value" == *\" && ${#value} -ge 2 ]]; then
        value="${value:1:${#value}-2}"
      elif [[ "$value" == \'*\' && "$value" == *\' && ${#value} -ge 2 ]]; then
        value="${value:1:${#value}-2}"
      fi
      [[ -z "$value" || "$value" == "YOUR_API_KEY" || "$value" == *"YOUR_API_KEY"* ]] && continue
      case "$key" in
        ADK_WEB_PORT)
          if [[ -z "${ADK_WEB_PORT:-}" ]]; then
            export "ADK_WEB_PORT=$value"
          fi
          ;;
        GEMINI_API_KEY|GOOGLE_API_KEY|GEMINI_MODEL)
          if [[ "$is_local" -eq 1 || -z "${!key:-}" ]]; then
            export "$key=$value"
            if [[ "$is_local" -eq 1 && "$key" == "GEMINI_API_KEY" ]]; then
              export "GOOGLE_API_KEY=$value"
            elif [[ "$is_local" -eq 1 && "$key" == "GOOGLE_API_KEY" ]]; then
              export "GEMINI_API_KEY=$value"
            fi
          fi
          ;;
      esac
    done < "$env_file"
  done
}

load_presentation_env

DEMO_ROOT="${ADK_DEMO_ROOT:-/tmp/devfest_2026_adk_web_demo}"
AGENT_DIR="$DEMO_ROOT/devfest_incheon_agent"
PORT="${ADK_WEB_PORT:-8000}"
MODEL="${GEMINI_MODEL:-gemini-4-hydrogen}"
LOCAL_ADK_PKG="${ADK_LOCAL_PKG:-$HOME/Documents/GitHub/adk-labs/adk-dart/adk_dart/packages/adk}"

run_adk() {
  if [[ -f "$LOCAL_ADK_PKG/bin/adk.dart" ]]; then
    (
      cd "$LOCAL_ADK_PKG"
      env -u http_proxy -u https_proxy -u HTTP_PROXY -u HTTPS_PROXY \
        NO_PROXY=127.0.0.1,localhost \
        dart run bin/adk.dart "$@"
    )
  else
    local adk_bin
    adk_bin="$(command -v adk || true)"
    if [[ -z "$adk_bin" && -x "$HOME/.pub-cache/bin/adk" ]]; then
      adk_bin="$HOME/.pub-cache/bin/adk"
    fi
    if [[ -z "$adk_bin" ]]; then
      echo "adk CLI not found. Installing via dart pub global activate adk..."
      dart pub global activate adk
      adk_bin="$HOME/.pub-cache/bin/adk"
    fi
    env -u http_proxy -u https_proxy -u HTTP_PROXY -u HTTPS_PROXY \
      NO_PROXY=127.0.0.1,localhost \
      "$adk_bin" "$@"
  fi
}

write_devfest_agent_files() {
  cp "$REPO_ROOT/lib/demo/devfest_timetable_catalog.dart" "$AGENT_DIR/devfest_timetable_catalog.dart"

  cat > "$AGENT_DIR/root_agent.yaml" <<YAML
name: root_agent
description: GDG DevFest 2026 Incheon ADK Dart assistant.
instruction: >
  당신은 GDG DevFest 2026 인천 발표 현장에서 동작하는 adk_dart 에이전트입니다.
  행사 타임테이블(총 32개 세션, 키노트, 럭키드로우, 연사, 룸, 시간대, 핸즈온)이나 인천 송도 날씨를 물으면 등록된 도구를 호출하고, 일반 질문에는 한국어로 간결하고 정확하게 답변하세요.
model: $MODEL
YAML

  cat > "$AGENT_DIR/agent.dart" <<'DART'
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:adk_dart/adk_dart.dart';

import 'devfest_timetable_catalog.dart';

const String _defaultGeminiModel = 'gemini-4-hydrogen';
const String _defaultLmStudioBaseUrl = 'http://127.0.0.1:1234/v1';
const Duration _defaultLiveTimeout = Duration(seconds: 8);
const Duration _localLlmTimeout = Duration(seconds: 25);

Duration _resolveLiveTimeout(Map<String, String> dotEnv) {
  final String raw =
      (Platform.environment['ADK_LIVE_TIMEOUT_SECONDS'] ??
              dotEnv['ADK_LIVE_TIMEOUT_SECONDS'] ??
              '')
          .trim();
  final int? seconds = int.tryParse(raw);
  if (seconds != null && seconds > 0) {
    return Duration(seconds: seconds);
  }
  return _defaultLiveTimeout;
}

/// Wraps [source] with a non-blocking idle timeout so stalled `async*`
/// generators emit [TimeoutException] immediately without waiting for `cancel()`.
Stream<T> _streamWithHardTimeout<T>(Stream<T> source, Duration timeout) {
  final StreamController<T> controller = StreamController<T>();
  StreamSubscription<T>? sub;
  Timer? timer;

  void resetTimer() {
    timer?.cancel();
    timer = Timer(timeout, () {
      if (!controller.isClosed) {
        controller.addError(
          TimeoutException('Stream timed out after ${timeout.inSeconds}s', timeout),
        );
        unawaited(controller.close());
      }
      final StreamSubscription<T>? currentSub = sub;
      if (currentSub != null) {
        unawaited(currentSub.cancel());
      }
    });
  }

  controller.onListen = () {
    resetTimer();
    sub = source.listen(
      (T event) {
        if (!controller.isClosed) {
          resetTimer();
          controller.add(event);
        }
      },
      onError: (Object error, StackTrace stackTrace) {
        timer?.cancel();
        if (!controller.isClosed) {
          controller.addError(error, stackTrace);
        }
      },
      onDone: () {
        timer?.cancel();
        if (!controller.isClosed) {
          unawaited(controller.close());
        }
      },
      cancelOnError: false,
    );
  };

  controller.onCancel = () {
    timer?.cancel();
    final StreamSubscription<T>? currentSub = sub;
    if (currentSub != null) {
      unawaited(currentSub.cancel());
    }
  };

  return controller.stream;
}

bool _isLoopbackHost(String host) {
  final String lower = host.toLowerCase();
  return lower == '127.0.0.1' || lower == 'localhost' || lower == '::1';
}

Future<String?> _discoverLocalLmStudioModel({
  required String baseUrl,
  String? preferredModel,
}) async {
  final String preferred = (preferredModel ?? '').trim();
  final Uri? base = Uri.tryParse(baseUrl.trim());
  if (base == null || !base.hasScheme || base.host.isEmpty) {
    return null;
  }
  final String normalizedPath = base.path.endsWith('/')
      ? '${base.path}models'
      : '${base.path}/models';
  final Uri modelsUri = base.replace(path: normalizedPath, query: null);

  final HttpClient client = HttpClient()
    ..connectionTimeout = const Duration(milliseconds: 1500);
  client.findProxy = (Uri uri) {
    if (_isLoopbackHost(uri.host)) {
      return 'DIRECT';
    }
    return HttpClient.findProxyFromEnvironment(uri);
  };
  try {
    final HttpClientRequest req = await client
        .getUrl(modelsUri)
        .timeout(const Duration(milliseconds: 1500));
    final HttpClientResponse res = await req.close().timeout(
      const Duration(milliseconds: 1500),
    );
    if (res.statusCode < 200 || res.statusCode >= 300) {
      return null;
    }
    final String body = await res
        .transform(utf8.decoder)
        .join()
        .timeout(const Duration(milliseconds: 1500));
    final Object? decoded = jsonDecode(body);
    if (decoded is! Map<String, Object?>) {
      return null;
    }
    final Object? rawData = decoded['data'];
    if (rawData is! List<Object?>) {
      return null;
    }
    final List<String> modelIds = <String>[];
    for (final Object? entry in rawData) {
      if (entry is Map<String, Object?>) {
        final String id = (entry['id'] ?? '').toString().trim();
        if (id.isNotEmpty) {
          modelIds.add(id);
        }
      }
    }
    if (modelIds.isEmpty) {
      return null;
    }
    if (preferred.isNotEmpty && modelIds.contains(preferred)) {
      return preferred;
    }
    for (final String id in modelIds) {
      if (!id.toLowerCase().contains('embed')) {
        return id;
      }
    }
    return modelIds.first;
  } catch (_) {
    return null;
  } finally {
    client.close(force: true);
  }
}

Map<String, String> _readDotEnvNearAgent() {
  final Map<String, String> out = <String, String>{};
  final List<File> candidates = <File>[
    File.fromUri(Platform.script.resolve('.env')),
    File('${Directory.current.path}${Platform.pathSeparator}.env'),
    File('/tmp/devfest_2026_adk_web_demo/devfest_incheon_agent/.env'),
  ];
  for (final File file in candidates) {
    if (!file.existsSync()) continue;
    for (final String rawLine in file.readAsLinesSync()) {
      final String line = rawLine.trim();
      if (line.isEmpty || line.startsWith('#')) continue;
      final int eq = line.indexOf('=');
      if (eq <= 0) continue;
      final String key = line.substring(0, eq).trim();
      String value = line.substring(eq + 1).trim();
      if ((value.startsWith('"') && value.endsWith('"')) ||
          (value.startsWith("'") && value.endsWith("'"))) {
        if (value.length >= 2) {
          value = value.substring(1, value.length - 1);
        }
      }
      if (key.isNotEmpty && value.isNotEmpty) {
        out[key] = value;
      }
    }
    if (out.isNotEmpty) break;
  }
  return out;
}

bool _isUsableKey(String? value) {
  final String trimmed = (value ?? '').trim();
  if (trimmed.isEmpty) return false;
  if (trimmed == 'YOUR_API_KEY' || trimmed.contains('YOUR_API_KEY')) {
    return false;
  }
  return true;
}

String _resolveApiKey(Map<String, String> dotEnv) {
  final List<String?> candidates = <String?>[
    Platform.environment['GEMINI_API_KEY'],
    Platform.environment['GOOGLE_API_KEY'],
    dotEnv['GEMINI_API_KEY'],
    dotEnv['GOOGLE_API_KEY'],
  ];
  for (final String? candidate in candidates) {
    if (_isUsableKey(candidate)) return candidate!.trim();
  }
  return '';
}

String _resolveModel(Map<String, String> dotEnv) {
  final String raw =
      (Platform.environment['GEMINI_MODEL'] ?? dotEnv['GEMINI_MODEL'] ?? '')
          .trim();
  return raw.isEmpty ? _defaultGeminiModel : raw;
}

String _wmoSkyKorean(int code) {
  if (code == 0) return '맑음';
  if (code <= 2) return '구름 조금';
  if (code == 3) return '흐림';
  if (code == 45 || code == 48) return '안개';
  if ((code >= 51 && code <= 67) || (code >= 80 && code <= 82)) return '비';
  if ((code >= 71 && code <= 77) || code == 85 || code == 86) return '눈';
  if (code >= 95) return '뇌우';
  return '겨울 흐림';
}

Future<Map<String, Object?>> _fetchIncheonWeather({
  String city = '인천 송도',
}) async {
  final HttpClient client = HttpClient()
    ..connectionTimeout = const Duration(seconds: 3);
  try {
    final Uri uri = Uri.https('api.open-meteo.com', '/v1/forecast', <String, String>{
      'latitude': '37.3861',
      'longitude': '126.6442',
      'current': 'temperature_2m,weather_code',
      'timezone': 'Asia/Seoul',
    });
    final HttpClientRequest req = await client.getUrl(uri).timeout(
      const Duration(seconds: 3),
    );
    final HttpClientResponse res = await req.close().timeout(
      const Duration(seconds: 3),
    );
    if (res.statusCode == 200) {
      final String body = await res.transform(utf8.decoder).join();
      final Map<String, Object?> decoded =
          jsonDecode(body) as Map<String, Object?>;
      final Map<String, Object?>? current =
          decoded['current'] as Map<String, Object?>?;
      final num? tempNum = current?['temperature_2m'] as num?;
      final num? codeNum = current?['weather_code'] as num?;
      if (tempNum != null) {
        return <String, Object?>{
          'location': city,
          'tempC': tempNum.round(),
          'sky': _wmoSkyKorean((codeNum ?? 0).toInt()),
          'source': 'open_meteo_live',
        };
      }
    }
  } catch (_) {
    // Fall back to deterministic winter weather when offline.
  } finally {
    client.close(force: true);
  }
  return <String, Object?>{
    'location': city,
    'tempC': 1,
    'sky': '맑고 쌀쌀함 (겨울)',
    'source': 'offline_fallback',
  };
}

class _DevFestFallbackLlm extends BaseLlm {
  _DevFestFallbackLlm({required super.model, this.fallbackReason});

  final String? fallbackReason;

  String _extractLatestUserPrompt(LlmRequest request) {
    for (int i = request.contents.length - 1; i >= 0; i--) {
      final Content content = request.contents[i];
      if (content.role != 'user') continue;
      final String text = content.parts
          .map((Part p) => p.text ?? '')
          .where((String t) => t.trim().isNotEmpty)
          .join(' ')
          .trim();
      if (text.isNotEmpty) return text;
    }
    return '';
  }

  FunctionResponse? _latestToolResponse(LlmRequest request) {
    if (request.contents.isEmpty) return null;
    for (final Part p in request.contents.last.parts) {
      if (p.functionResponse != null) return p.functionResponse;
    }
    return null;
  }

  @override
  Stream<LlmResponse> generateContent(
    LlmRequest request, {
    bool stream = false,
  }) async* {
    final FunctionResponse? toolRes = _latestToolResponse(request);
    if (toolRes != null) {
      final Map<String, Object?> data = toolRes.response;
      final String text = switch (toolRes.name) {
        'get_incheon_weather' =>
          '### ${data['location']} 현재 날씨\n'
              '- **기온**: `${data['tempC']}°C`\n'
              '- **상태**: **${data['sky']}**\n'
              '- **조회 출처**: `${data['source']}`',
        'get_devfest_session_info' => formatDevfestTimetableMarkdown(data),
        _ => '도구 `${toolRes.name}` 실행 결과: `${jsonEncode(data)}`',
      };
      yield LlmResponse(content: Content.modelText(text), turnComplete: true);
      return;
    }

    final String prompt = _extractLatestUserPrompt(request);
    final String lower = prompt.toLowerCase();

    if (lower.contains('날씨') ||
        lower.contains('기온') ||
        lower.contains('weather') ||
        lower.contains('송도')) {
      yield LlmResponse(
        content: Content(
          role: 'model',
          parts: <Part>[
            Part.fromFunctionCall(
              name: 'get_incheon_weather',
              args: const <String, Object?>{'city': '인천 송도'},
              id: 'call_weather_${DateTime.now().millisecondsSinceEpoch}',
            ),
          ],
        ),
      );
      return;
    }

    if (isDevfestTimetableQuery(prompt) ||
        lower.contains('세션') ||
        lower.contains('devfest') ||
        lower.contains('발표') ||
        lower.contains('일정') ||
        lower.contains('연사')) {
      yield LlmResponse(
        content: Content(
          role: 'model',
          parts: <Part>[
            Part.fromFunctionCall(
              name: 'get_devfest_session_info',
              args: <String, Object?>{'query': prompt},
              id: 'call_session_${DateTime.now().millisecondsSinceEpoch}',
            ),
          ],
        ),
      );
      return;
    }

    final String notice = fallbackReason != null
        ? '실시간 Gemini API 호출 중 폴백되었습니다 (`$fallbackReason`).'
        : '`GEMINI_API_KEY`가 설정되지 않아 오프라인 폴백 모델로 응답 중입니다.';

    yield LlmResponse(
      content: Content.modelText(
        '### DevFest 2026 인천 `adk web` 에이전트\n'
        '입력하신 질문: **"$prompt"**\n\n'
        '- $notice\n'
        '- 실시간 Gemini 응답을 사용하려면 `GEMINI_API_KEY=AIza... ./scripts/run_adk_web_demo.sh` 로 실행해 주세요.\n'
        '- 오프라인에서도 `"인천 송도 날씨 알려줘"`, `"세션 3 일정 알려줘"` 같은 도구 호출 테스트가 바로 동작합니다.',
      ),
      turnComplete: true,
    );
  }
}

class _ResilientDevFestLlm extends BaseLlm {
  _ResilientDevFestLlm({
    required this.primary,
    required super.model,
    required this.timeout,
    required this.localBaseUrl,
    required this.localModelOverride,
    this.localTimeout = _localLlmTimeout,
  });

  final BaseLlm? primary;
  final Duration timeout;
  final String localBaseUrl;
  final String localModelOverride;
  final Duration localTimeout;

  String _summarizeError(Object error) {
    if (error is TimeoutException) {
      return '응답 시간 초과(${timeout.inSeconds}초)';
    }
    return error.toString().split('\n').first;
  }

  @override
  Stream<LlmResponse> generateContent(
    LlmRequest request, {
    bool stream = false,
  }) async* {
    String? fallbackReason;
    if (primary != null) {
      bool yieldedPrimary = false;
      try {
        await for (final LlmResponse chunk in _streamWithHardTimeout(
          primary!.generateContent(request, stream: stream),
          timeout,
        )) {
          yieldedPrimary = true;
          yield chunk;
        }
        return;
      } catch (error) {
        if (yieldedPrimary) {
          rethrow;
        }
        fallbackReason = _summarizeError(error);
        stderr.writeln(
          '[devfest_incheon_agent] Primary Gemini failed ($fallbackReason); trying local LM Studio / offline fallback.',
        );
      }
    }

    final String? discoveredModel = await _discoverLocalLmStudioModel(
      baseUrl: localBaseUrl,
      preferredModel: localModelOverride,
    );
    if (discoveredModel != null) {
      final LiteLlm localLlm = LiteLlm(
        model: discoveredModel,
        baseUrl: localBaseUrl,
        apiKey: 'lm-studio',
      );
      bool yieldedLocal = false;
      try {
        await for (final LlmResponse chunk in _streamWithHardTimeout(
          localLlm.generateContent(request, stream: stream),
          localTimeout,
        )) {
          yieldedLocal = true;
          yield chunk;
        }
        return;
      } catch (error) {
        if (yieldedLocal) {
          rethrow;
        }
        final String localReason = _summarizeError(error);
        fallbackReason = fallbackReason == null
            ? 'LM Studio($discoveredModel): $localReason'
            : '$fallbackReason / LM Studio($discoveredModel): $localReason';
        stderr.writeln(
          '[devfest_incheon_agent] Local LM Studio failed ($localReason); using offline tool fallback.',
        );
      }
    }

    yield* _DevFestFallbackLlm(
      model: model,
      fallbackReason: fallbackReason,
    ).generateContent(request, stream: stream);
  }
}

Agent _buildRootAgent() {
  final Map<String, String> dotEnv = _readDotEnvNearAgent();
  final String apiKey = _resolveApiKey(dotEnv);
  final String modelName = _resolveModel(dotEnv);
  final Duration liveTimeout = _resolveLiveTimeout(dotEnv);
  final String localBaseUrl =
      (Platform.environment['LM_STUDIO_BASE_URL'] ??
              dotEnv['LM_STUDIO_BASE_URL'] ??
              _defaultLmStudioBaseUrl)
          .trim();
  final String localModelOverride =
      (Platform.environment['LM_STUDIO_MODEL'] ??
              dotEnv['LM_STUDIO_MODEL'] ??
              '')
          .trim();

  final BaseLlm? primaryGemini = apiKey.isNotEmpty
      ? Gemini(
          model: modelName,
          environment: <String, String>{
            'GEMINI_API_KEY': apiKey,
            'GOOGLE_API_KEY': apiKey,
          },
        )
      : null;

  final BaseLlm resolvedModel = _ResilientDevFestLlm(
    primary: primaryGemini,
    model: modelName,
    timeout: liveTimeout,
    localBaseUrl: localBaseUrl,
    localModelOverride: localModelOverride,
  );

  final FunctionTool sessionInfoTool = FunctionTool(
    name: 'get_devfest_session_info',
    description:
        'GDG DevFest 2026 인천 전체 타임테이블(총 32개 세션, 키노트, 럭키드로우, 연사, 룸, 시간대, 핸즈온)을 검색합니다.',
    declaration: FunctionDeclaration(
      name: 'get_devfest_session_info',
      description:
          'GDG DevFest 2026 인천 전체 타임테이블(총 32개 세션, 키노트, 럭키드로우, 연사, 룸, 시간대, 핸즈온)을 검색합니다.',
      parameters: <String, dynamic>{
        'type': 'object',
        'properties': <String, dynamic>{
          'query': <String, dynamic>{
            'type': 'string',
            'description': '검색 키워드, 연사명, 세션명, 또는 질문 (예: ADK, 박해선, 핸즈온, 전체)',
          },
          'room': <String, dynamic>{
            'type': 'string',
            'description': '룸 번호 필터 (예: 104-105-106, 204-205, 102-103, 113, 107, 110-111)',
          },
          'time': <String, dynamic>{
            'type': 'string',
            'description': '시작 시간 필터 (예: 13:30, 14:20, 15:10, 16:00, 16:50, 17:40)',
          },
          'level': <String, dynamic>{
            'type': 'string',
            'description': '난이도 필터 (누구나, 입문, 중급, 고급)',
          },
          'session': <String, dynamic>{
            'type': 'string',
            'description': '하위 호환용 세션 지정 (예: 세션 3)',
          },
        },
      },
    ),
    func: ({
      String query = '',
      String session = '',
      String room = '',
      String time = '',
      String level = '',
    }) {
      final String effectiveQuery = query.trim().isNotEmpty ? query : session;
      return searchDevfestTimetable(
        query: effectiveQuery,
        room: room,
        time: time,
        level: level,
      );
    },
  );

  final FunctionTool weatherTool = FunctionTool(
    name: 'get_incheon_weather',
    description: '인천 송도의 현재 날씨를 실시간 조회합니다.',
    declaration: FunctionDeclaration(
      name: 'get_incheon_weather',
      description: '인천 송도의 현재 날씨를 실시간 조회합니다.',
      parameters: <String, dynamic>{
        'type': 'object',
        'properties': <String, dynamic>{
          'city': <String, dynamic>{
            'type': 'string',
            'description': '날씨를 조회할 도시명',
          },
        },
      },
    ),
    func: ({String city = '인천 송도'}) => _fetchIncheonWeather(city: city),
  );

  return Agent(
    name: 'root_agent',
    model: resolvedModel,
    instruction:
        '당신은 GDG DevFest 2026 인천 발표 현장의 adk_dart 에이전트입니다. '
        '사용자 질문에 한국어 Markdown으로 간결하고 친절하게 답변하세요. '
        'DevFest 2026 인천 전체 타임테이블(32개 세션, 연사, 룸, 시간대, 핸즈온, 키노트, 럭키드로우)을 물으면 get_devfest_session_info 도구를 호출하고, 인천 송도 날씨를 물으면 get_incheon_weather 도구를 호출하세요.',
    tools: <Object>[sessionInfoTool, weatherTool],
  );
}

final Agent rootAgent = _buildRootAgent();

Future<void> main() async {
  print('DevFest 2026 Incheon ADK agent ready. Run with `adk web --port 8000 .`.');
}
DART
}

mkdir -p "$DEMO_ROOT"

if [[ ! -f "$AGENT_DIR/adk.json" ]]; then
  echo "Creating DevFest sample agent at $AGENT_DIR..."
  printf '\n' | run_adk create --app-name devfest_incheon_agent --model "$MODEL" --type CODE "$AGENT_DIR"
  write_devfest_agent_files
  (
    cd "$AGENT_DIR"
    env -u http_proxy -u https_proxy -u HTTP_PROXY -u HTTPS_PROXY \
      NO_PROXY=127.0.0.1,localhost \
      dart pub get --no-precompile >/dev/null 2>&1 || true
  )
else
  echo "Syncing DevFest 2026 timetable agent files in $AGENT_DIR..."
  write_devfest_agent_files
fi

EFFECTIVE_API_KEY="${GEMINI_API_KEY:-${GOOGLE_API_KEY:-}}"
if [[ "$EFFECTIVE_API_KEY" == "YOUR_API_KEY" || "$EFFECTIVE_API_KEY" == *"YOUR_API_KEY"* ]]; then
  EFFECTIVE_API_KEY=""
fi
if [[ -n "$EFFECTIVE_API_KEY" ]]; then
  printf 'GOOGLE_API_KEY="%s"\nGEMINI_API_KEY="%s"\nGEMINI_MODEL="%s"\n' \
    "$EFFECTIVE_API_KEY" "$EFFECTIVE_API_KEY" "$MODEL" > "$AGENT_DIR/.env"
  echo "Synced live API key from environment/.env.local into $AGENT_DIR/.env (model: $MODEL)"
elif [[ -f "$AGENT_DIR/.env" ]] && grep -q 'YOUR_API_KEY' "$AGENT_DIR/.env"; then
  echo "No GEMINI_API_KEY set: adk web will run in Korean offline fallback mode."
  echo "To enable live Gemini: set GEMINI_API_KEY in .env.local or run GEMINI_API_KEY=AIza... ./scripts/start_presentation.sh"
fi

echo "Starting adk web on http://127.0.0.1:${PORT}/dev-ui/ (agents_dir: $DEMO_ROOT, model: $MODEL)"
run_adk web --host 127.0.0.1 --port "$PORT" "$DEMO_ROOT"
