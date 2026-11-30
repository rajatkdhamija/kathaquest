import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'parent_gate.dart';

/// Opens an external link, always behind the parent gate.
Future<void> openLinkForParent(BuildContext context, WidgetRef ref, Uri uri) async {
  if (!await requireParent(context, ref)) return;
  final opened = await launchUrl(uri, mode: LaunchMode.externalApplication).catchError((Object _) => false);
  if (!opened && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('That link could not be opened.')));
  }
}
