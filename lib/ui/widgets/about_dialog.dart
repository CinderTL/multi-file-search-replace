import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme.dart';

const patreonUrl = 'https://www.patreon.com/LixTools';
const lixToolsUrl = 'https://www.lixtools.com';

Future<void> openExternalUrl(String url) async {
  final uri = Uri.parse(url);
  final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
  if (!ok) {
    throw Exception('Could not open $url');
  }
}

Future<void> showAboutAppDialog(BuildContext context) async {
  final info = await PackageInfo.fromPlatform();
  if (!context.mounted) return;

  return showDialog<void>(
    context: context,
    builder: (context) {
      return AlertDialog(
        title: const Text('About'),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Multi-File Search',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
              const SizedBox(height: 8),
              Text('Version ${info.version} (build ${info.buildNumber})'),
              const SizedBox(height: 16),
              const Text(
                'Search and replace text across many file types in a folder.',
              ),
              const SizedBox(height: 16),
              const Text(
                'To help keep it updated and for continued development, '
                'please support us financially.',
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              try {
                await openExternalUrl(lixToolsUrl);
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('$e')),
                  );
                }
              }
            },
            child: const Text('LixTools'),
          ),
          TextButton(
            onPressed: () async {
              try {
                await openExternalUrl(patreonUrl);
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('$e')),
                  );
                }
              }
            },
            child: const Text('Patreon'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.accent,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      );
    },
  );
}
