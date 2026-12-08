---
name: 룰렛
description: 부부가 고민될 때 돌리는 핀 돌림판
colors:
  bg: "#F5F0E6"
  card: "#FFFDF8"
  ink: "#2A1D14"
  muted: "#6B5B4E"
  button: "#C8372D"
  on-button: "#FFF8EA"
  rim-hi: "#E6C877"
  rim-mid: "#B8892E"
  rim-lo: "#8A6420"
  hub: "#3A2A1E"
  pin: "#F4F4F0"
  flap: "#EFE2C6"
  flap-line: "#3A2A1E"
  wood: "#E8D6B4"
  wood-lo: "#D2B88E"
  slot-1: "#C8372D"
  slot-2: "#F3E3B5"
  slot-3: "#1F6F64"
  slot-4: "#F2B632"
  slot-5: "#2F4A7A"
  slot-6: "#F4C7B8"
  slot-7: "#5B3A7A"
  slot-8: "#BFD8A5"
  slot-9: "#9CCBD6"
  slot-10: "#8C5A2E"
  slot-11: "#E8A15A"
  slot-12: "#3E6B3A"
  dark-bg: "#17120E"
  dark-card: "#241C16"
  dark-ink: "#F2E9DC"
  dark-muted: "#B5A797"
  dark-button: "#E0CFA0"
  dark-on-button: "#21170F"
typography:
  home-title:
    fontFamily: "Noto Sans KR"
    fontSize: "36sp"
    fontWeight: 900
    letterSpacing: "-1px"
  title:
    fontFamily: "Noto Sans KR"
    fontSize: "20sp"
    fontWeight: 700
  slot-name:
    fontFamily: "Noto Sans KR"
    fontSize: "22sp"
    fontWeight: 700
    lineHeight: 1.12
  slot-name-small:
    fontFamily: "Noto Sans KR"
    fontSize: "18sp"
    fontWeight: 700
    lineHeight: 1.12
  result-name:
    fontFamily: "Noto Sans KR"
    fontSize: "40sp"
    fontWeight: 800
    lineHeight: 1.15
  body:
    fontFamily: "Noto Sans KR"
    fontSize: "15sp"
    fontWeight: 500
  caption:
    fontFamily: "Noto Sans KR"
    fontSize: "14sp"
    fontWeight: 400
  button:
    fontFamily: "Noto Sans KR"
    fontSize: "17sp"
    fontWeight: 700
rounded:
  button: "16dp"
  card: "18dp"
  result: "20dp"
  sheet: "24dp"
components:
  button-primary:
    backgroundColor: "{colors.button}"
    textColor: "{colors.on-button}"
    typography: "{typography.button}"
    rounded: "{rounded.button}"
    height: "56dp"
  folder-row:
    backgroundColor: "{colors.card}"
    rounded: "{rounded.card}"
    padding: "16dp 8dp 16dp 20dp"
  result-card:
    backgroundColor: "{colors.card}"
    rounded: "{rounded.result}"
    padding: "14dp 20dp 16dp"
---

# 룰렛 디자인

## Overview

손으로 돌리는 진짜 핀 돌림판. 금색 테두리의 핀이 맨 위 가죽 딸깍판을 치며 느려지다 한 칸에 선다.
밝은 테마는 낮의 나무판, 어두운 테마는 같은 판의 밤. 카지노 빨강·검정 판, 꽃가루, 화면 흔들림은 쓰지 않는다.
방향은 사용자가 고른 「핀 돌림판」(2026-12-07). 코드의 기준값은 `lib/palette.dart`, `lib/wheel.dart`.

## Colors

- 칸 색 12개는 후보 순서대로 쓴다. 9~12번째(하늘·캐러멜·주황·숲초록)는 마지막 후보가 첫 칸(빨강) 옆에 와도 구분되는 순서다. 후보가 2~4개라 칸을 반복하면 같은 후보는 같은 색이다.
- 칸 위 글자는 어두운 칸(1·3·5·7번)에 크림, 밝은 칸(2·4·6·8번)에 먹색. 모든 쌍이 4.5:1 이상이다.
- 어두운 테마는 칸 색·바탕·버튼을 한 단계 눌러 쓴다(`Palette.dark`). 버튼은 크림 바탕에 먹색 글자.
- 결과 때 나머지 칸 위 검정 45%, 뽑힌 칸 테두리는 먹색 5dp 위 크림 2dp(두 테마 같음).

## Typography

- Noto Sans KR 가변 글꼴 하나(굵기 100~900). 한글·영문·문장부호만 남겨 4.6MB로 줄였다. 한자는 폰 글꼴로 대신 그린다.
- 판 위 이름: 6칸 이하 22sp, 7~8칸 18sp, 두 줄까지. 띄어쓰기에서만 줄을 바꾸고, 한 낱말이 칸보다 넓으면 13sp까지 줄인다. 9~12칸은 가운데(축 바깥)에서 테두리 쪽으로 한 줄 17sp, 넘치면 12sp까지 줄이고 말줄임표. 판 위 이름은 폰 글자 크기 설정을 따르지 않는다(칸 크기가 정해져 있다).
- 결과 이름: 6자 이하 40sp, 그보다 길면 30sp, 800.

## Layout

- 판 지름은 화면 폭 −48dp, 최대 336dp. 판 위로 딸깍판이 23 나온다(336 기준 그림을 FittedBox로 맞춘다).
- 폴더 화면: 앱 바 → 후보 수 한 줄(24dp) → 판 → 결과 카드(나올 때만, 280ms로 아래를 밀어냄) → 2열 후보 목록 → 아래 고정 버튼.
- 후보 목록은 글자 배율 1.3 이상이거나 폭 360dp 미만이면 1열.

## Elevation & Depth

- 판: 아래로 10dp, 흐림 26dp, 검정 24% 그림자. 판 위 빛(가운데 흰 7%, 가장자리 검정 10%)과 위쪽 안쪽 그림자는 화면에 고정되고 판만 돈다.
- 핀: 반짝임·그림자 방향은 화면에 고정, 위치만 판과 함께 돈다.
- 카드: 아래 1dp, 흐림 2dp의 아주 옅은 그림자.

## Shapes

- 판: 테두리 14dp, 칸 반지름 154dp, 핀 반지름 161dp(지름 8dp), 가운데 축 64dp·나사 18dp.
- 딸깍판: 30×54dp 눈물 모양 가죽, 축 (15, 11), 안쪽 점선 바느질.
- 홈 작은 판: 지름 60dp, 테두리 3dp, 축 12dp. 후보 2개 미만이면 나뭇결 판.

## Components

- 돌리기 버튼: 「돌리기」 → 도는 중 「돌리는 중」(55%, 누를 수 없음) → 결과 뒤 「다시 돌리기」. 후보 2개 미만이면 「후보 넣기」.
- 앱 바: 소리 켜기/끄기(돌 때도 누를 수 있음), 기록, 후보 편집(돌 때는 막음).
- 후보 편집 시트: 「후보 편집 · n/8」, 줄마다 색 점·이름·고치기·지우기, 「후보 넣기」, 폴더 이름 바꾸기·지우기. 이미 있는 이름은 입력 칸에서 막는다.

### 움직임

- 뽑기는 돌기 전에 한 번: 후보 `nextInt(n)` → 같은 후보의 칸 중 하나 → 멈추는 모양. 손 방향·빠르기는 결과를 바꾸지 않는다.
- 4~5바퀴 + 남은 각도. 버튼은 4.9초, 손으로 민 판은 빠를수록 짧게(5.2~4.6초). 처음 0.18초 가속, 그 뒤 빠르기가 (1−u)²로 줄어 정확히 선다.
- 멈추는 모양: 핀 사이 50%, 핀을 겨우 넘김 25%, 핀에 걸렸다 1~2° 되밀림 25%(0.24초). 멈춘 곳은 칸 경계에서 4° 넘게 떨어진다.
- 딸깍판: 핀 5.5° 앞에서 밀리기 시작해 최대 26° 휨, 핀이 지나가면 용수철(약 14Hz)로 돌아온다.
- 결과: 서는 순간 진동·저장 → 0.4초 쉼 → 나머지 칸 어둡게(0.22초) · 카드 올라옴(0.28초) · 목록 이름 굵게 · 「다시 돌리기」.
- 손으로 돌리기: 축 가까이(48dp 안)는 잡지 않음, 8dp 움직이면 잡힘, 놓을 때 200°/s 이상이면 돌고 아니면 조금 미끄러지다 멈춤(뽑기 없음).
- 폰의 「애니메이션 삭제」 설정과 상관없이 평소대로 돈다(사용자 결정, 2026-12-07).

### 소리·진동

- 핀이 딸깍판을 넘을 때만 한 번. 소리는 초당 12번까지, 빠를수록 작게(0.18·0.30·0.45). 처음부터 켜짐(사용자 결정).
- 진동: 아주 빠를 때(600°/s 이상) 없음, 중간 selectionClick, 느릴 때 lightImpact, 0.25초에 한 번까지. 서기 직전 0.25초는 비우고, 서는 순간 mediumImpact 한 번.

## Do's and Don'ts

- 하지 말 것: 마지막 핀에서 다시 뽑기·최근 결과 피하기 같은 결과를 바꾸는 연출, 꽃가루·화면 흔들림·승리 음악, 시작 전 카운트다운, 후보 이름 말줄임(목록·결과), 회전 중 추가 입력 예약.
- 할 것: 같은 후보는 같은 색, 뽑힌 칸 하나·카드 하나·목록 한 줄만 강조, 돌던 중 화면을 나가도 뽑힌 결과는 기록에 남김.
