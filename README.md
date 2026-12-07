# 룰렛 (roulette)

고민되는 것마다 폴더를 만들고 후보를 넣어, 3×3 판 둘레를 도는 불빛으로 하나를 정하는 안드로이드 앱.

- 폴더마다 후보 8개까지, 모두 같은 확률
- 가운데를 누르거나 판 위에 원을 그리면 돌아감
- 폴더마다 뽑힌 결과를 전부 기록
- 서버 없음. 폴더·후보·기록은 그 폰에만 저장

## 설치

```bash
flutter build apk --release
adb install build/app/outputs/flutter-apk/app-release.apk
```
