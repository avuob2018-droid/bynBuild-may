import 'dart:async';
import 'dart:isolate';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';

import 'analysis/analyzer.dart';
import 'models.dart';

class AppState extends ChangeNotifier {
  AnalysisResult? result;
  bool busy = false;
  double progress = 0;
  String message = '';
  String? error;
  int tab = 0;

  Isolate? _iso;
  ReceivePort? _rp;
  Completer<void>? _done;

  void setTab(int i) {
    tab = i;
    notifyListeners();
  }

  void clearError() {
    error = null;
    notifyListeners();
  }

  Future<void> pickAndAnalyze() async {
    if (busy) return;
    try {
      final FilePickerResult? r = await FilePicker.platform.pickFiles(type: FileType.any, withData: false);
      if (r == null || r.files.isEmpty) return;
      final PlatformFile f = r.files.first;
      final String? p = f.path;
      if (p == null) {
        error = 'تعذّر الوصول إلى مسار الملف المختار';
        notifyListeners();
        return;
      }
      await analyze(p, f.name);
    } catch (e) {
      busy = false;
      error = 'فشل اختيار الملف: $e';
      notifyListeners();
    }
  }

  Future<void> analyze(String path, String name) async {
    if (busy) return;
    busy = true;
    error = null;
    progress = 0;
    message = 'بدء التحليل…';
    notifyListeners();

    final ReceivePort rp = ReceivePort();
    _rp = rp;
    final Completer<void> done = Completer<void>();
    _done = done;

    void finish() {
      busy = false;
      rp.close();
      _iso?.kill(priority: Isolate.immediate);
      _iso = null;
      _rp = null;
      if (!done.isCompleted) done.complete();
      notifyListeners();
    }

    rp.listen((dynamic m) {
      if (done.isCompleted) return;
      if (m is Map) {
        if (m['p'] != null) {
          progress = (m['p'] as num).toDouble();
          message = (m['m'] ?? '') as String;
          notifyListeners();
        } else if (m['done'] != null) {
          result = m['done'] as AnalysisResult;
          progress = 1;
          message = 'اكتمل التحليل';
          finish();
        } else if (m['err'] != null) {
          error = m['err'] as String;
          finish();
        }
      } else if (m is List) {
        error = 'خطأ أثناء التحليل: ${m.isNotEmpty ? m.first : ''}';
        finish();
      } else if (m == null) {
        error = 'توقّف التحليل بشكل غير متوقع (ربما بسبب كبر حجم الملف ونقص الذاكرة)';
        finish();
      }
    });

    try {
      _iso = await Isolate.spawn<List<Object>>(
        analyzeMain,
        <Object>[rp.sendPort, path, name],
        onError: rp.sendPort,
        onExit: rp.sendPort,
      );
    } catch (e) {
      error = 'تعذّر بدء التحليل: $e';
      finish();
    }
    await done.future;
  }

  void cancel() {
    if (!busy) return;
    _iso?.kill(priority: Isolate.immediate);
    _iso = null;
    _rp?.close();
    _rp = null;
    busy = false;
    message = '';
    if (_done != null && !_done!.isCompleted) _done!.complete();
    notifyListeners();
  }
}

final AppState app = AppState();
