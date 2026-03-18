import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/extensions/context_extensions.dart';
import '../../../core/utils/validators.dart';
import '../../../database/models/menu_item_model.dart';
import '../viewmodel/menu_viewmodel.dart';

/// Screen to add a new menu item.
class AddMenuItemScreen extends ConsumerStatefulWidget {
  const AddMenuItemScreen({super.key});

  @override
  ConsumerState<AddMenuItemScreen> createState() => _AddMenuItemScreenState();
}

class _AddMenuItemScreenState extends ConsumerState<AddMenuItemScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _priceController = TextEditingController();
  final _descController = TextEditingController();
  final _hsnController = TextEditingController();

  MenuCategoryEnum _category = MenuCategoryEnum.mainCourse;
  double _gstPercent = 5.0;
  String _unit = 'plate';

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _descController.dispose();
    _hsnController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;

    final success = await ref.read(menuViewModelProvider.notifier).addItem(
          name: _nameController.text.trim(),
          price: double.parse(_priceController.text),
          gstPercent: _gstPercent,
          category: _category,
          description: _descController.text.trim().isEmpty
              ? null
              : _descController.text.trim(),
          hsnCode: _hsnController.text.trim().isEmpty
              ? null
              : _hsnController.text.trim(),
          unit: _unit,
        );

    if (success && mounted) {
      context.showSuccessSnackBar('Menu item added successfully');
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Menu Item'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Name
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Item Name *',
                  prefixIcon: Icon(Icons.restaurant),
                ),
                validator: (v) => Validators.required(v, fieldName: 'Name'),
              ),
              const SizedBox(height: 16),

              // Price
              TextFormField(
                controller: _priceController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Price (₹) *',
                  prefixIcon: Icon(Icons.currency_rupee),
                ),
                validator: Validators.combine([
                  (v) => Validators.required(v, fieldName: 'Price'),
                  (v) => Validators.positiveNumber(v, fieldName: 'Price'),
                ]),
              ),
              const SizedBox(height: 16),

              // Category dropdown
              DropdownButtonFormField<MenuCategoryEnum>(
                value: _category,
                decoration: const InputDecoration(
                  labelText: 'Category',
                  prefixIcon: Icon(Icons.category),
                ),
                items: MenuCategoryEnum.values
                    .map((c) => DropdownMenuItem(
                          value: c,
                          child: Text(c.name),
                        ))
                    .toList(),
                onChanged: (v) => setState(() => _category = v!),
              ),
              const SizedBox(height: 16),

              // GST Rate dropdown
              DropdownButtonFormField<double>(
                value: _gstPercent,
                decoration: const InputDecoration(
                  labelText: 'GST Rate',
                  prefixIcon: Icon(Icons.percent),
                ),
                items: AppConstants.gstRates
                    .map((r) => DropdownMenuItem(
                          value: r,
                          child: Text('${r.toStringAsFixed(0)}%'),
                        ))
                    .toList(),
                onChanged: (v) => setState(() => _gstPercent = v!),
              ),
              const SizedBox(height: 16),

              // Unit dropdown
              DropdownButtonFormField<String>(
                value: _unit,
                decoration: const InputDecoration(
                  labelText: 'Unit',
                  prefixIcon: Icon(Icons.straighten),
                ),
                items: const [
                  DropdownMenuItem(value: 'plate', child: Text('Plate')),
                  DropdownMenuItem(value: 'piece', child: Text('Piece')),
                  DropdownMenuItem(value: 'kg', child: Text('Kilogram')),
                  DropdownMenuItem(value: 'litre', child: Text('Litre')),
                  DropdownMenuItem(value: 'glass', child: Text('Glass')),
                  DropdownMenuItem(value: 'bowl', child: Text('Bowl')),
                ],
                onChanged: (v) => setState(() => _unit = v!),
              ),
              const SizedBox(height: 16),

              // Description
              TextFormField(
                controller: _descController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Description (optional)',
                  prefixIcon: Icon(Icons.description),
                ),
              ),
              const SizedBox(height: 16),

              // HSN Code
              TextFormField(
                controller: _hsnController,
                decoration: const InputDecoration(
                  labelText: 'HSN/SAC Code (optional)',
                  prefixIcon: Icon(Icons.tag),
                ),
              ),
              const SizedBox(height: 32),

              // Save Button
              FilledButton.icon(
                onPressed: _handleSave,
                icon: const Icon(Icons.save),
                label: const Text('Save Item'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
