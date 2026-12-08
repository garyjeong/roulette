---
version: 2
slug: "lib-main-dart"
primary_target: "lib/main.dart"
related_targets: ["lib/folder_screen.dart", "lib/wheel.dart", "lib/home_screen.dart"]
---

# 룰렛 앱 화면 (Flutter, Android)

- 모드: Operate. 부부 두 사람이 고민될 때 꺼내 바로 돌린다.
- 화면: 홈(폴더 목록) · 폴더(핀 돌림판, 후보 목록, 후보 편집 시트) · 기록.
- 결정: 후보 12개까지(2026-12-08 8개에서 올림), 모두 같은 확률. 결과는 폴더마다 전부 기록. 첫 화면은 빈 판 + 「새 폴더」. 서버 없음.
- 방향은 사용자가 고정(2026-12-07): 「실제 룰렛처럼」 3안 중 「핀 돌림판」. 캔버스 https://claude.ai/artifact/Mxb1eAWB1xyLYe9sBX5XUX (Pin·PinResult·PinTwo·PinEight·PinHome), 확인받은 흐름도 검토 https://claude.ai/artifact/4r4mTAnFB1a6ux3Dg17AvU (판 1796632695-4515).
- 옛 방향 「순환 보드」(3×3 판 둘레를 도는 불빛)는 이 판으로 대체됐다.

## Direction contract

THESIS: 손으로 돌리는 진짜 핀 돌림판. 금색 테두리에 꽂힌 핀이 맨 위 가죽 딸깍판을 치며 느려지다 한 칸에 멈춘다. 카지노 빨강·검정, 꽃가루, 화면 흔들림을 거부한다.
OWN-WORLD: 크림 바탕 #F5F0E6 / 밤 #17120E, 금색 테두리 그라디언트, 8색 칸(빨강·크림·청록·노랑·남색·살구·보라·연두, 반복 칸은 같은 색), 가죽 딸깍판, 짙은 밤색 축. Noto Sans KR 하나.
STORY: 폴더를 열면 후보 색으로 나뉜 판과 후보 목록이 보이고, 「돌리기」나 손으로 민 판이 4~5바퀴 돌며 딸깍거리다 멈추고, 0.4초 뒤 뽑힌 칸만 밝게 남고 「뽑혔어요」 카드가 올라온다.
FIRST VIEWPORT: 앱 바(뒤로·폴더 이름·소리·기록·편집), 후보 수 한 줄, 화면 폭 −48(최대 336dp) 판과 위 딸깍판, 결과 카드 자리, 2열 후보 목록, 아래 고정 56dp 버튼.
FORM: 사용자 고정 방향, 내 목록 순위 없음.
FINISH: 에뮬레이터(Pixel 7, API 36) 밝음·어두움 캡처는 .impeccable/review/*.webp. 실제 폰에서 소리·진동·프레임은 아직 확인 안 함.
