import 'dart:io';
import 'package:pdfrx/pdfrx.dart';
import 'package:wx_dart/wx_dart.dart';
import 'ui/reader_frame.dart';

class StudioReaderApp extends WxApp {
  final List<String> initialPaths;

  StudioReaderApp(this.initialPaths);

  @override
  bool isTouch() => Platform.isAndroid || Platform.isIOS;

  @override
  bool onInit() {
    // Catppuccin Latte default (Light mode), matching Studio Code Editor screenshot.
    setAppearance(wxAPPEARANCE_LIGHT);
    final frame = StudioReaderFrame(null, initialPaths: initialPaths);
    frame.show();
    return true;
  }

  @override
  int onExit() => 0;
}

void main(List<String> args) {
  pdfrxFlutterInitialize();
  final app = StudioReaderApp(args);
  app.run();
  app.dispose();
}
