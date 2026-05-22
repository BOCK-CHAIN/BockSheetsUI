import 'dart:io';

Future<void> openExternalLink(String url) async {
  if (Platform.isWindows) {
    await Process.start('rundll32', ['url.dll,FileProtocolHandler', url]);
    return;
  }

  if (Platform.isMacOS) {
    await Process.start('open', [url]);
    return;
  }

  await Process.start('xdg-open', [url]);
}
