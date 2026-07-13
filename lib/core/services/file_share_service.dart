import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

class FileShareService {
  Future<void> sharePdf({
    required Uint8List pdfBytes,
    required String fileName,
    String? text,
  }) async {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/$fileName');
    await file.writeAsBytes(pdfBytes);
    await Share.shareXFiles(
      [XFile(file.path)],
      text: text,
    );
  }

  Future<void> shareText({
    required String text,
    String? subject,
  }) async {
    await Share.share(text, subject: subject);
  }

  Future<bool> shareWhatsApp(String text) async {
    final encoded = Uri.encodeComponent(text);
    final whatsappUrl = Uri.parse('whatsapp://send?text=$encoded');
    if (await canLaunchUrl(whatsappUrl)) {
      await launchUrl(whatsappUrl, mode: LaunchMode.externalApplication);
      return true;
    }
    await Share.share(text, subject: 'Recibo de Pago');
    return false;
  }
}
