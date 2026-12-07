import 'package:flutter/material.dart';

import 'folder_screen.dart';
import 'main.dart';
import 'palette.dart';
import 'store.dart';
import 'wheel.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  Future<void> _newFolder(BuildContext context) async {
    final name = await askName(context, title: '새 폴더', action: '만들기', hint: '예: 저녁식사, 여행하기');
    if (name == null || !context.mounted) return;
    final f = store.addFolder(name);
    // 막 만든 폴더는 후보가 없으니 바로 후보 넣기를 연다.
    Navigator.push(context, MaterialPageRoute(builder: (_) => FolderScreen(folderId: f.id, startEditing: true)));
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
                  label: const Text('새 폴더'),
                ),
          body: SafeArea(
            child: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 28, 20, 20),
                    child: Text('룰렛',
                        style: TextStyle(
                            fontSize: 36, fontWeight: FontWeight.w900, letterSpacing: -1, height: 1.2, color: p.ink)),
                  ),
                ),
                if (folders.isEmpty)
                  SliverFillRemaining(hasScrollBody: false, child: _Empty(onCreate: () => _newFolder(context)))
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
    final radius = BorderRadius.circular(18);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: radius,
        boxShadow: const [BoxShadow(color: Color(0x122A1D14), blurRadius: 2, offset: Offset(0, 1))],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: radius,
          onTap: () =>
              Navigator.push(context, MaterialPageRoute(builder: (_) => FolderScreen(folderId: folder.id))),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 96),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 8, 16),
              child: Row(
                children: [
                  MiniWheel(count: folder.items.length, size: 60),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(folder.name,
                            style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                height: 1.3,
                                letterSpacing: -0.3,
                                color: p.ink)),
                        const SizedBox(height: 4),
                        Text('후보 ${folder.items.length}개', style: TextStyle(fontSize: 14, color: p.muted)),
                      ],
                    ),
                  ),
                  SizedBox.square(dimension: 48, child: Icon(Icons.chevron_right_rounded, color: p.muted)),
                ],
              ),
            ),
          ),
        ),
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
          const MiniWheel(count: 0, size: 132, flapper: true),
          const SizedBox(height: 28),
          Text('첫 폴더를 만들어 보세요',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: -0.3, color: p.ink)),
          const SizedBox(height: 8),
          Text('저녁 메뉴, 여행지처럼\n고민되는 것마다 폴더를 하나씩 만들어요.',
              textAlign: TextAlign.center, style: TextStyle(fontSize: 15, height: 1.5, color: p.muted)),
          const SizedBox(height: 28),
          FilledButton.icon(
            onPressed: onCreate,
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 56),
              padding: const EdgeInsetsDirectional.only(start: 22, end: 28),
            ),
            icon: const Icon(Icons.add),
            label: const Text('새 폴더'),
          ),
        ],
      ),
    );
  }
}
