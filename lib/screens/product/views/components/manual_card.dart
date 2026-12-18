import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../components/ui/ui.dart';
import 'delivery_info_card.dart';

/// "Product manual" row — opens the PDF in the device's browser / PDF viewer,
/// which handles viewing and saving it.
class ManualCard extends StatelessWidget {
  const ManualCard({super.key, required this.url});

  final String url;

  Future<void> _open(BuildContext context) async {
    final uri = Uri.tryParse(url);
    final ok = uri != null &&
        await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      AppSnack.error(context, 'Could not open the manual.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return PdpIconRow(
      icon: Icons.picture_as_pdf_outlined,
      title: 'Download manual',
      subtitle: 'Full specifications and instructions · PDF',
      trailingIcon: Icons.download_rounded,
      onTap: () => _open(context),
    );
  }
}
