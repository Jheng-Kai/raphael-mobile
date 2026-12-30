import 'package:flutter_test/flutter_test.dart';
import 'package:raphael_mobile/ui/files/file_preview.dart';

void main() {
  test('files open by media type and by document suffix', () {
    expect(previewKind({'mime': 'text/plain'}), PreviewKind.text);
    expect(
      previewKind({'name': 'notes.MD', 'mime': 'text/plain'}),
      PreviewKind.markdown,
    );
    expect(previewKind({'mime': 'application/pdf'}), PreviewKind.pdf);
    expect(previewKind({'mime': 'image/png'}), PreviewKind.picture);
    expect(previewKind({'name': 'secret.pdf.bin'}), PreviewKind.other);
  });
}
