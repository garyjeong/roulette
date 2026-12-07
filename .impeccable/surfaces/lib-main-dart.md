---
version: 1
slug: "lib-main-dart"
primary_target: "lib/main.dart"
related_targets: []
---

# 룰렛 앱 화면 (Flutter, Android)

- 모드: Operate. 부부 두 사람이 고민될 때 꺼내 바로 돌린다.
- 화면: 홈(폴더 목록) · 폴더(순환 보드, 편집) · 기록.
- 결정: 후보 8개까지, 판은 항상 3×3. 결과는 폴더마다 전부 기록. 첫 화면은 빈 화면 + 「새 폴더」. 서버 없음.
- 방향은 사용자가 고정: 코덱스와 상의한 3안 「순환 보드」(캔버스 https://claude.ai/artifact/Mxb1eAWB1xyLYe9sBX5XUX 3번 줄).

## Direction contract

THESIS: 후보를 모두 펼친 3×3 판 둘레를 선택 불빛이 돌다가 멈춘다. 원판+삼각표+큰 버튼이라는 룰렛 앱 기본 배치를 거부한다.
OWN-WORLD: 연녹 바탕 #F1F4EE, 짙은 초록 #47783D 하나만 강조·불빛, 칸은 연두 #DBE8CB·연노랑 #EDE3AC·연청록 #D2E4DE 세 색 순환. 둥근 18dp 타일, 굵은 한글 제목. 어두운 테마는 같은 판의 밤 버전.
STORY: 폴더를 열면 후보 전부가 한눈에 보이고, 가운데를 누르면 불빛이 칸마다 떨림과 함께 돌다 멈추고, 가운데에 뽑힌 이름이 크게 뜬다.
FIRST VIEWPORT: 위 앱 바(뒤로·폴더 이름·기록·편집), 그 아래 후보 수 한 줄, 화면 폭을 채우는 정사각 3×3 판(가운데는 원형 돌리기 버튼), 판 아래 안내 한 줄, 결과 뒤에만 아래쪽 「다시 돌리기」.
FORM: 사용자 고정 방향(코덱스 3안), 내 목록 순위 없음. seed:71d3dba790cf288f (이 방향은 굴림이 아니라 사용자 선택).
FINISH: unreviewed and undocumented is unfinished; this build ends with the finish review, the verdict, DESIGN.md, and every shipping raster carrying its provenance
