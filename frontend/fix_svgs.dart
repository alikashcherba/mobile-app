import 'dart:io';

void main() {
  final directory =
      Directory('c:/Users/vsevo/Brian-dead/brian_app/assets/icons');
  final files = directory
      .listSync()
      .whereType<File>()
      .where((f) => f.path.endsWith('.svg'));

  for (final file in files) {
    String content = file.readAsStringSync();

    // Remove filter attributes e.g. filter="url(#filter0_i_256_1089)"
    content = content.replaceAll(RegExp(r'\s*filter="[^"]*"'), '');

    // Remove <defs>...</defs> tags entirely
    content = content.replaceAll(RegExp(r'<defs>[\s\S]*?<\/defs>'), '');

    // Remove <g> and </g> tags that were just wrappers for the filter (optional,
    // but flutter_svg can parse empty <g> just fine. Let's just remove the empty ones or all <g> that have no attributes)
    // Actually, <g> without attributes is fine for flutter_svg. But wait, after removing filter="..." the <g> becomes <g>
    // let's leave <g> and </g> alone, or remove <g> and </g> if they only enclose paths.
    // Leaving `<g>` and `</g>` is perfectly valid SVG.

    file.writeAsStringSync(content);
    print('Cleaned ${file.path}');
  }
}
