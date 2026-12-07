import 'package:flutter/material.dart';

import 'folder_screen.dart';
import 'main.dart';
import 'palette.dart';
import 'store.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  Future<void> _newFolder(BuildContext context) async {
    final name = await askName(context,
        title: '새 폴더', action: '만들기', hint: '예: 저녁식사, 여행하기');
    if (name == null || !context.mounted) return;
    final f = store.addFolder(name);
    // 막 만든 폴더는 후보가 없으니 바로 편집으로 연다.
    Navigator.push(context,
        MaterialPageRoute(builder: (_) => FolderScreen(folderId: f.id, startEditing: true)));
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final folders = store.folders;
        return Scaffold(
          floatingActionButton: folders.isEmpty
              ? null
              : FloatingActionButton.extended(
                  onPressed: () => _newFolder(context),
                  icon: const Icon(Icons.add),
                  label: const Text('새 폴더', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                ),
          body: SafeArea(
            child: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 28, 20, 20),
                    child: Text('룰렛',
                        style: TextStyle(
                            fontSize: 36, fontWeight: FontWeight.w900, letterSpacing: -1, color: p.ink)),
                  ),
                ),
                if (folders.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: _Empty(onCreate: () => _newFolder(context)),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
                    sliver: SliverList.separated(
                      itemCount: folders.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, i) => _FolderRow(folder: folders[i]),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _FolderRow extends StatelessWidget {
  const _FolderRow({required this.folder});
  final Folder folder;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Material(
      color: p.surface,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.push(
            context, MaterialPageRoute(builder: (_) => FolderScreen(folderId: folder.id))),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 96),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Row(
              children: [
                MiniBoard(count: folder.items.length, size: 60),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(folder.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: -0.4, color: p.ink)),
                      const SizedBox(height: 4),
                      Text('후보 ${folder.items.length}개', style: TextStyle(fontSize: 14, color: p.muted)),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, color: p.muted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 홈에서 폴더 옆에 보이는 작은 판. 후보 수만큼 칸이 채워진다.
class MiniBoard extends StatelessWidget {
  const MiniBoard({super.key, required this.count, required this.size});
  final int count;
  final double size;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final colors = List<Color>.filled(9, p.empty);
    for (var i = 0; i < count && i < ring.length; i++) {
      colors[ring[i]] = p.tile(i);
    }
    colors[4] = p.bg;
    final gap = size / 20;
    return SizedBox.square(
      dimension: size,
      child: Column(
        children: [
          for (var r = 0; r < 3; r++) ...[
            if (r > 0) SizedBox(height: gap),
            Expanded(
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                for (var c = 0; c < 3; c++) ...[
                  if (c > 0) SizedBox(width: gap),
                  Expanded(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                          color: colors[r * 3 + c], borderRadius: BorderRadius.circular(size / 15)),
                    ),
                  ),
                ],
              ]),
            ),
          ],
        ],
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.onCreate});
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 0, 32, 48),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const MiniBoard(count: 0, size: 132),
          const SizedBox(height: 28),
          Text('첫 폴더를 만들어 보세요',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: p.ink)),
          const SizedBox(height: 8),
          Text('저녁 메뉴, 여행지처럼\n고민되는 것마다 폴더를 하나씩 만들어요.',
              textAlign: TextAlign.center, style: TextStyle(fontSize: 15, height: 1.5, color: p.muted)),
          const SizedBox(height: 28),
          FilledButton.icon(onPressed: onCreate, icon: const Icon(Icons.add), label: const Text('새 폴더')),
        ],
      ),
    );
  }
}
