import 'package:flutter/material.dart';

import 'palette.dart';
import 'store.dart';

const _weekdays = ['월', '화', '수', '목', '금', '토', '일'];

String dayLabel(DateTime d, DateTime now) {
  final day = DateTime(d.year, d.month, d.day);
  final today = DateTime(now.year, now.month, now.day);
  final diff = today.difference(day).inDays;
  if (diff == 0) return '오늘';
  if (diff == 1) return '어제';
  final y = d.year == now.year ? '' : '${d.year}년 ';
  return '$y${d.month}월 ${d.day}일 ${_weekdays[d.weekday - 1]}요일';
}

String timeLabel(DateTime d) {
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  return '${d.hour < 12 ? '오전' : '오후'} $h:${d.minute.toString().padLeft(2, '0')}';
}

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key, required this.folder});
  final Folder folder;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final now = DateTime.now();
    final picks = folder.picks.reversed.toList();
    final rows = <Widget>[];
    String? lastDay;
    for (final pick in picks) {
      final day = dayLabel(pick.at, now);
      if (day != lastDay) {
        rows.add(Padding(
          padding: EdgeInsets.fromLTRB(4, lastDay == null ? 4 : 24, 4, 8),
          child: Text(day, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: p.muted)),
        ));
        lastDay = day;
      }
      rows.add(Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(16)),
        child: Row(
          children: [
            Expanded(
              child: Text(pick.name,
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: p.ink)),
            ),
            Text(timeLabel(pick.at),
                style: TextStyle(fontSize: 14, color: p.muted, fontFeatures: const [FontFeature.tabularFigures()])),
          ],
        ),
      ));
    }

    return Scaffold(
      appBar: AppBar(title: Text('${folder.name} 기록')),
      body: picks.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text('아직 돌린 기록이 없어요.\n판을 돌리면 뽑힌 것이 여기에 쌓여요.',
                    textAlign: TextAlign.center, style: TextStyle(fontSize: 15, height: 1.5, color: p.muted)),
              ),
            )
          : ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 32), children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
                child: Text('모두 ${picks.length}번 돌렸어요', style: TextStyle(fontSize: 14, color: p.muted)),
              ),
              ...rows,
            ]),
    );
  }
}
