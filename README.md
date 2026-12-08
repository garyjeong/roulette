# 룰렛 (roulette)

고민되는 것마다 폴더를 만들고 후보를 넣어, 핀 돌림판을 돌려 하나를 정하는 안드로이드 앱.

- 폴더마다 후보 12개까지, 모두 같은 확률
- 「돌리기」를 누르거나 판을 손으로 밀면 4~5바퀴 돌다 맨 위 딸깍판에 걸려 멈춤
- 딸깍 소리(앱 바 스피커로 끔)와 진동
- 폴더마다 뽑힌 결과를 전부 기록
- 서버 없음. 폴더·후보·기록은 그 폰에만 저장
- 글꼴: Noto Sans KR (SIL Open Font License, `assets/fonts/OFL.txt`). 한글·영문만 남겨 줄인 가변 글꼴

## 설치

```bash
flutter build apk --release
adb install build/app/outputs/flutter-apk/app-release.apk
```
