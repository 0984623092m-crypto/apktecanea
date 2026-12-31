import 'dart:io';

import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';

// تنزيلات GitHub محجوبة دون VPN، فتمر عبر وسيط Cloudflare
const _proxy = 'https://crimson-dew-6c8e.0984623092m.workers.dev/';

String downloadUrl(String url) => url.replaceFirst('https://github.com/', _proxy);

/// ملفات PDF داخل مجلد التطبيق الخاص، دون صلاحيات تخزين
class FileStore {
  FileStore._(this._root);

  final Directory _root;

  static Future<FileStore> open() async {
    final base = await getApplicationSupportDirectory();
    return FileStore._(Directory('${base.path}/files'));
  }

  // الرابط ضمن الاسم كي يُنزَّل الملف من جديد إذا استُبدل
  File local(Map<String, dynamic> file) =>
      File('${_root.path}/${file['id']}-${(file['file_url'] as String).hashCode}.pdf');

  Future<File> download(Map<String, dynamic> file, {void Function(double)? onProgress}) async {
    final target = local(file);
    if (await target.exists()) return target;
    await _root.create(recursive: true);
    final part = '${target.path}.part';
    await Dio().download(
      downloadUrl(file['file_url'] as String),
      part,
      onReceiveProgress: (done, total) {
        if (total > 0) onProgress?.call(done / total);
      },
    );
    return File(part).rename(target.path);
  }

  Future<void> remove(Map<String, dynamic> file) async {
    final target = local(file);
    if (await target.exists()) await target.delete();
  }
}
