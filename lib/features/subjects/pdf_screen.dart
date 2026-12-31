import 'package:flutter/material.dart';
import 'package:hive_ce/hive.dart';
import 'package:open_filex/open_filex.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../data/local_store.dart';

class PdfScreen extends StatelessWidget {
  const PdfScreen({super.key, required this.path, required this.title, required this.fileId});

  final String path;
  final String title;
  final String fileId;

  @override
  Widget build(BuildContext context) {
    final box = Hive.box(HiveStore.settingsBox);
    final key = 'page:$fileId'; // آخر صفحة مقروءة
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          IconButton(
            tooltip: 'فتح بتطبيق خارجي',
            icon: const Icon(Icons.open_in_new),
            onPressed: () => OpenFilex.open(path),
          ),
        ],
      ),
      body: PdfViewer.file(
        path,
        initialPageNumber: box.get(key) as int? ?? 1,
        params: PdfViewerParams(
          onPageChanged: (page) {
            if (page != null) box.put(key, page);
          },
        ),
      ),
    );
  }
}
