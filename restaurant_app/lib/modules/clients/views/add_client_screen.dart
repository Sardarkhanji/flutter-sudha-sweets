import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/extensions/context_extensions.dart';
import '../../../core/utils/validators.dart';
import '../../../database/models/client_model.dart';
import '../viewmodel/client_viewmodel.dart';

class AddClientScreen extends ConsumerStatefulWidget {
  const AddClientScreen({super.key});

  @override
  ConsumerState<AddClientScreen> createState() => _AddClientScreenState();
}

class _AddClientScreenState extends ConsumerState<AddClientScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _contactCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _deptNameCtrl = TextEditingController();
  final _deptCodeCtrl = TextEditingController();
  final _gstinCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  ClientTypeEnum _clientType = ClientTypeEnum.private_;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _contactCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _addressCtrl.dispose();
    _deptNameCtrl.dispose();
    _deptCodeCtrl.dispose();
    _gstinCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;

    final success = await ref.read(clientViewModelProvider.notifier).addClient(
      name: _nameCtrl.text.trim(),
      clientType: _clientType,
      contactPerson: _contactCtrl.text.trim().isEmpty ? null : _contactCtrl.text.trim(),
      phone: _phoneCtrl.text.trim().isEmpty ? null : _phoneCtrl.text.trim(),
      email: _emailCtrl.text.trim().isEmpty ? null : _emailCtrl.text.trim(),
      address: _addressCtrl.text.trim().isEmpty ? null : _addressCtrl.text.trim(),
      departmentName: _deptNameCtrl.text.trim().isEmpty ? null : _deptNameCtrl.text.trim(),
      departmentCode: _deptCodeCtrl.text.trim().isEmpty ? null : _deptCodeCtrl.text.trim(),
      gstin: _gstinCtrl.text.trim().isEmpty ? null : _gstinCtrl.text.trim(),
      notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
    );

    if (success && mounted) {
      context.showSuccessSnackBar('Client added successfully');
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isGovt = _clientType == ClientTypeEnum.government;

    return Scaffold(
      appBar: AppBar(title: const Text('Add Client')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Client type selector
              SegmentedButton<ClientTypeEnum>(
                segments: const [
                  ButtonSegment(
                    value: ClientTypeEnum.private_,
                    label: Text('Private'),
                    icon: Icon(Icons.person),
                  ),
                  ButtonSegment(
                    value: ClientTypeEnum.government,
                    label: Text('Government'),
                    icon: Icon(Icons.account_balance),
                  ),
                ],
                selected: {_clientType},
                onSelectionChanged: (s) => setState(() => _clientType = s.first),
              ),
              const SizedBox(height: 24),

              // Name
              TextFormField(
                controller: _nameCtrl,
                decoration: InputDecoration(
                  labelText: isGovt ? 'Department / Organization Name *' : 'Client Name *',
                  prefixIcon: const Icon(Icons.badge),
                ),
                validator: (v) => Validators.required(v, fieldName: 'Name'),
              ),
              const SizedBox(height: 16),

              // Government-specific fields
              if (isGovt) ...[
                TextFormField(
                  controller: _deptNameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Department Name',
                    prefixIcon: Icon(Icons.domain),
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _deptCodeCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Department Code',
                    prefixIcon: Icon(Icons.tag),
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Contact person
              TextFormField(
                controller: _contactCtrl,
                decoration: const InputDecoration(
                  labelText: 'Contact Person',
                  prefixIcon: Icon(Icons.person_outline),
                ),
              ),
              const SizedBox(height: 16),

              // Phone
              TextFormField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Phone',
                  prefixIcon: Icon(Icons.phone),
                ),
                validator: Validators.phone,
              ),
              const SizedBox(height: 16),

              // Email
              TextFormField(
                controller: _emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  prefixIcon: Icon(Icons.email),
                ),
                validator: Validators.email,
              ),
              const SizedBox(height: 16),

              // Address
              TextFormField(
                controller: _addressCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Address',
                  prefixIcon: Icon(Icons.location_on),
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 16),

              // GSTIN
              TextFormField(
                controller: _gstinCtrl,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  labelText: 'GSTIN',
                  prefixIcon: Icon(Icons.receipt_long),
                  hintText: 'e.g., 22AAAAA0000A1Z5',
                ),
                validator: Validators.gstin,
              ),
              const SizedBox(height: 16),

              // Notes
              TextFormField(
                controller: _notesCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Notes',
                  prefixIcon: Icon(Icons.notes),
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 32),

              FilledButton.icon(
                onPressed: _handleSave,
                icon: const Icon(Icons.save),
                label: const Text('Save Client'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
