import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maheksync/app/modules/pan_save/services/pan_compression_service.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const channel = MethodChannel('net.nfet.printing');
  const codec = StandardMethodCodec();
  for (final pages in [1, 3]) {
    test(
      'PDF encodes $pages rendered pages and checks output byte budgets',
      () async {
        final doc = pw.Document();
        for (int i = 0; i < pages; i++) {
          doc.addPage(
            pw.Page(
              pageFormat: i.isEven
                  ? PdfPageFormat.a4
                  : PdfPageFormat.letter.landscape,
              build: (_) => pw.Text('Page $i'),
            ),
          );
        }
        final input = await doc.save();
        // Unit-test the real encoding and verification passes against synthetic
        // RGBA frames at the printing plugin boundary. No OS print UI required.
        messenger.setMockMethodCallHandler(channel, (call) async {
          final args = call.arguments as Map;
          final payload = args['doc'] as Uint8List;
          final job = args['job'];
          final scale = args['scale'] as double;
          final subset = (args['pages'] as List?)?.cast<int>();
          final count = RegExp(
            r'/Type\s*/Page\b',
          ).allMatches(String.fromCharCodes(payload)).length;
          Future<void> signal(String method, Map<String, dynamic> params) =>
              messenger.handlePlatformMessage(
                channel.name,
                codec.encodeMethodCall(
                  MethodCall(method, {'job': job, ...params}),
                ),
                (_) {},
              );
          for (final page in subset ?? List.generate(count, (i) => i)) {
            final width = ((page.isEven ? 180 : 256) * scale).round();
            final height = ((page.isEven ? 256 : 180) * scale).round();
            final image = Uint8List(width * height * 4)
              ..fillRange(0, width * height * 4, 255);
            image.fillRange(0, width * 8, 0);
            await signal('onPageRasterized', {
              'width': width,
              'height': height,
              'image': image,
            });
          }
          await signal('onPageRasterEnd', {});
          return null;
        });
        addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
        final sizes = <int>[];
        int count = 0;
        final result = await compressPanPdf(
          input,
          onCount: (n) => count = n,
          onPage: (_, size) => sizes.add(size),
          cancelled: () => false,
        );
        expect(count, pages);
        expect(sizes.length, pages);
        expect(sizes, everyElement(lessThanOrEqualTo(300 * 1024)));
        expect(result.length, lessThanOrEqualTo(300 * 1024 * pages));
        expect(result, isNot(orderedEquals(input)));
        expect(String.fromCharCodes(result.take(5)), '%PDF-');
        await expectLater(
          compressPanPdf(
            Uint8List.fromList([1, 2, 3]),
            onCount: (_) {},
            onPage: (_, _) {},
            cancelled: () => false,
          ),
          throwsFormatException,
        );
      },
    );
  }
}
