import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/auth/auth_service.dart';
import '../../../core/extensions/context_extensions.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          // Business Info
          _SettingsSection(
            title: 'Business',
            children: [
              ListTile(
                leading: const Icon(Icons.store),
                title: const Text('Business Details'),
                subtitle: const Text('Name, address'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.showInfoSnackBar('Business details editor coming soon.'),
              ),
              ListTile(
                leading: const Icon(Icons.image),
                title: const Text('Logo'),
                subtitle: const Text('Set your business logo for invoices'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.showInfoSnackBar('Place logo at assets/images/logo.png'),
              ),
            ],
          ),

          // Invoice Settings
          _SettingsSection(
            title: 'Invoice',
            children: [
              ListTile(
                leading: const Icon(Icons.numbers),
                title: const Text('Invoice Numbering'),
                subtitle: const Text('Prefix and sequence'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.showInfoSnackBar('Invoice numbering settings coming soon.'),
              ),
              ListTile(
                leading: const Icon(Icons.description),
                title: const Text('Terms & Conditions'),
                subtitle: const Text('Default terms for invoices'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.showInfoSnackBar('Terms editor coming soon.'),
              ),
              ListTile(
                leading: const Icon(Icons.percent),
                title: const Text('Default GST Rate'),
                subtitle: const Text('5%'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.showInfoSnackBar('GST defaults can be configured in menu items.'),
              ),
            ],
          ),

          // Users
          _SettingsSection(
            title: 'Users & Access',
            children: [
              ListTile(
                leading: const Icon(Icons.people),
                title: const Text('Manage Users'),
                subtitle: const Text('Add staff, set roles'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.showInfoSnackBar('User management coming soon.'),
              ),
              ListTile(
                leading: const Icon(Icons.pin),
                title: const Text('Set PIN'),
                subtitle: const Text('Quick login PIN'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.showInfoSnackBar('PIN setup coming soon.'),
              ),
            ],
          ),

          // Sync
          _SettingsSection(
            title: 'Data & Sync',
            children: [
              ListTile(
                leading: const Icon(Icons.sync),
                title: const Text('Sync Settings'),
                subtitle: const Text('Cloud sync configuration'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.showInfoSnackBar('Sync settings coming soon.'),
              ),
              ListTile(
                leading: const Icon(Icons.backup),
                title: const Text('Backup & Restore'),
                subtitle: const Text('Local database backup'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.showInfoSnackBar('Backup & restore coming soon.'),
              ),
            ],
          ),

          // Printer
          _SettingsSection(
            title: 'Printing',
            children: [
              ListTile(
                leading: const Icon(Icons.print),
                title: const Text('Bluetooth Printer'),
                subtitle: const Text('Connect thermal printer'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.showInfoSnackBar('Printer setup coming soon.'),
              ),
            ],
          ),

          // About
          _SettingsSection(
            title: 'About',
            children: [
              ListTile(
                leading: const Icon(Icons.info_outline),
                title: const Text('App Version'),
                subtitle: const Text('1.0.0'),
              ),
              ListTile(
                leading: const Icon(Icons.logout),
                title: Text('Sign Out',
                    style: TextStyle(color: context.colorScheme.error)),
                onTap: () {
                  ref.read(authStateProvider.notifier).logout();
                },
              ),
            ],
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}

class _SettingsSection extends StatelessWidget {
  const _SettingsSection({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          child: Text(
            title,
            style: context.textTheme.titleSmall?.copyWith(
              color: context.colorScheme.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        ...children,
        const Divider(),
      ],
    );
  }
}
