# AI 자동 번역 채팅

한국어로 입력하면 번역기가 영어로 바꿔 Claude에게 보내고, Claude의 영어 답변을 다시 한국어로 번역해서 보여주는 앱입니다. Claude에는 영어만 오가기 때문에 대화 기록도 영어로 쌓여요.

```
한국어 입력 → [번역기] → 영어 → Claude API → 영어 답변 → [번역기] → 한국어
```

- 번역기는 Claude가 아닌 DeepL, Google 번역, 또는 무료 로컬 NLLB 중에서 고릅니다.
- 코드 블록과 `인라인 코드`는 번역하지 않고 그대로 둡니다.
- 말풍선마다 "영어 원문 보기"로 실제로 오간 영어를 확인할 수 있어요.
- 화면 아래에 이번 대화에서 쓴 Claude 토큰 수가 표시됩니다.

Flutter 앱이라 macOS, iPhone, Android, Windows, Linux에서 모두 돌아갑니다.

## 실행하기 (맥 기준)

1. Flutter 설치: `brew install --cask flutter` (iPhone/맥 앱 빌드에는 Xcode도 필요)
2. 이 폴더에서:
   ```bash
   flutter pub get
   flutter run -d macos      # 맥 앱
   flutter run -d <기기>      # 연결한 iPhone / Android (flutter devices 로 확인)
   ```
3. 처음 실행하면 설정 화면이 열립니다. 키를 넣고 저장하세요.

## 필요한 키

| 항목 | 발급처 | 비고 |
|---|---|---|
| Claude API 키 | console.anthropic.com | 필수 |
| DeepL API 키 | deepl.com/pro-api | 무료 플랜 월 50만 자 |
| Google 번역 API 키 | Google Cloud 콘솔 → Cloud Translation API | 월 50만 자 무료 |
| 로컬 NLLB | 아래 참고 | 키 없음, 완전 무료 |

키는 이 기기 안에만 저장되고, 각 서비스로 직접 전송됩니다.

## 무료 로컬 번역 (NLLB)

NLLB 모델은 휴대폰 앱 안에 넣기엔 너무 커서(약 2.5GB), 컴퓨터에서 작은 번역 서버로 돌리고 앱이 거기에 접속합니다.

```bash
cd tools/nllb_server
pip install -r requirements.txt
python server.py                  # 같은 맥에서 앱을 쓸 때
python server.py --host 0.0.0.0   # 같은 Wi-Fi의 폰에서 쓸 때 (앱 설정에 http://맥IP:8765 입력)
```

번역 품질은 DeepL이나 Google보다 떨어질 수 있어요.

## 모델과 설정

- 기본 모델은 Claude Opus 5.5이고, 설정에서 Sonnet 5.5 / Haiku 5.5로 바꿀 수 있어요. 토큰 비용을 줄이려면 Haiku나 effort `low`가 가장 효과적입니다.
- Opus/Sonnet은 안전 필터로 거절될 때 다른 모델로 자동 재시도하는 서버 측 fallback을 켜 두었습니다.

## 구조

```
lib/
  main.dart                     앱 시작
  screens/chat_screen.dart      채팅 화면
  screens/settings_screen.dart  설정 화면 (API 키, 모델, 번역기)
  services/chat_controller.dart 번역 → Claude → 번역 흐름
  services/claude_client.dart   Claude Messages API 호출
  translators/                  DeepL / Google / 로컬 NLLB 번역기
tools/nllb_server/              무료 로컬 번역 서버 (Python)
```
