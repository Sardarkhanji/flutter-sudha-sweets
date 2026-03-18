import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../database/models/invoice_model.dart';
import '../../../database/models/invoice_item_model.dart';
import '../repository/invoice_repository.dart';

// ── Invoice List ViewModel ──────────────────────────────────────────────

class InvoiceListState {
  const InvoiceListState({
    this.invoices = const [],
    this.isLoading = false,
    this.error,
    this.statusFilter,
  });

  final List<InvoiceModel> invoices;
  final bool isLoading;
  final String? error;
  final InvoiceStatusEnum? statusFilter;

  InvoiceListState copyWith({
    List<InvoiceModel>? invoices,
    bool? isLoading,
    String? error,
    InvoiceStatusEnum? statusFilter,
    bool clearFilter = false,
  }) {
    return InvoiceListState(
      invoices: invoices ?? this.invoices,
      isLoading: isLoading ?? this.isLoading,
      error: error,
      statusFilter: clearFilter ? null : (statusFilter ?? this.statusFilter),
    );
  }
}

final invoiceListViewModelProvider =
    StateNotifierProvider<InvoiceListViewModel, InvoiceListState>((ref) {
  final repo = ref.watch(invoiceRepositoryProvider);
  return InvoiceListViewModel(repo);
});

class InvoiceListViewModel extends StateNotifier<InvoiceListState> {
  InvoiceListViewModel(this._repo) : super(const InvoiceListState()) {
    loadInvoices();
  }

  final InvoiceRepository _repo;

  Future<void> loadInvoices() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final invoices = state.statusFilter != null
          ? await _repo.getByStatus(state.statusFilter!)
          : await _repo.getAll();
      state = state.copyWith(invoices: invoices, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  void filterByStatus(InvoiceStatusEnum? status) {
    if (status == null) {
      state = state.copyWith(clearFilter: true);
    } else {
      state = state.copyWith(statusFilter: status);
    }
    loadInvoices();
  }

  Future<bool> cancelInvoice(String invoiceId) async {
    final result = await _repo.cancelInvoice(invoiceId);
    return result.when(
      success: (_) {
        loadInvoices();
        return true;
      },
      failure: (f) {
        state = state.copyWith(error: f.message);
        return false;
      },
    );
  }
}

// ── Create Invoice ViewModel ────────────────────────────────────────────

class CreateInvoiceState {
  const CreateInvoiceState({
    this.clientId,
    this.clientName,
    this.invoiceType = InvoiceTypeEnum.gst,
    this.gstType = GstTypeEnum.intraState,
    this.items = const [],
    this.subtotal = 0,
    this.cgstAmount = 0,
    this.sgstAmount = 0,
    this.igstAmount = 0,
    this.discountAmount = 0,
    this.totalAmount = 0,
    this.notes,
    this.isSubmitting = false,
    this.error,
  });

  final String? clientId;
  final String? clientName;
  final InvoiceTypeEnum invoiceType;
  final GstTypeEnum gstType;
  final List<InvoiceLineItemInput> items;
  final double subtotal;
  final double cgstAmount;
  final double sgstAmount;
  final double igstAmount;
  final double discountAmount;
  final double totalAmount;
  final String? notes;
  final bool isSubmitting;
  final String? error;

  CreateInvoiceState copyWith({
    String? clientId,
    String? clientName,
    InvoiceTypeEnum? invoiceType,
    GstTypeEnum? gstType,
    List<InvoiceLineItemInput>? items,
    double? subtotal,
    double? cgstAmount,
    double? sgstAmount,
    double? igstAmount,
    double? discountAmount,
    double? totalAmount,
    String? notes,
    bool? isSubmitting,
    String? error,
  }) {
    return CreateInvoiceState(
      clientId: clientId ?? this.clientId,
      clientName: clientName ?? this.clientName,
      invoiceType: invoiceType ?? this.invoiceType,
      gstType: gstType ?? this.gstType,
      items: items ?? this.items,
      subtotal: subtotal ?? this.subtotal,
      cgstAmount: cgstAmount ?? this.cgstAmount,
      sgstAmount: sgstAmount ?? this.sgstAmount,
      igstAmount: igstAmount ?? this.igstAmount,
      discountAmount: discountAmount ?? this.discountAmount,
      totalAmount: totalAmount ?? this.totalAmount,
      notes: notes ?? this.notes,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      error: error,
    );
  }
}

final createInvoiceViewModelProvider =
    StateNotifierProvider.autoDispose<CreateInvoiceViewModel, CreateInvoiceState>(
        (ref) {
  final repo = ref.watch(invoiceRepositoryProvider);
  return CreateInvoiceViewModel(repo);
});

class CreateInvoiceViewModel extends StateNotifier<CreateInvoiceState> {
  CreateInvoiceViewModel(this._repo) : super(const CreateInvoiceState());

  final InvoiceRepository _repo;

  /// Set client.
  void setClient(String clientId, String clientName) {
    state = state.copyWith(clientId: clientId, clientName: clientName);
  }

  /// Set invoice type.
  void setInvoiceType(InvoiceTypeEnum type) {
    state = state.copyWith(invoiceType: type);
    _recalculate();
  }

  /// Set GST type.
  void setGstType(GstTypeEnum type) {
    state = state.copyWith(gstType: type);
    _recalculate();
  }

  /// Add item from menu dropdown.
  void addItem(InvoiceLineItemInput item) {
    final items = [...state.items, item];
    state = state.copyWith(items: items);
    _recalculate();
  }

  /// Remove item at index.
  void removeItem(int index) {
    final items = [...state.items]..removeAt(index);
    state = state.copyWith(items: items);
    _recalculate();
  }

  /// Update item quantity.
  void updateQuantity(int index, double quantity) {
    final items = [...state.items];
    items[index] = InvoiceLineItemInput(
      menuItemId: items[index].menuItemId,
      itemName: items[index].itemName,
      quantity: quantity,
      unitPrice: items[index].unitPrice,
      gstPercent: items[index].gstPercent,
      hsnCode: items[index].hsnCode,
      unit: items[index].unit,
    );
    state = state.copyWith(items: items);
    _recalculate();
  }

  /// Set discount.
  void setDiscount(double amount) {
    state = state.copyWith(discountAmount: amount);
    _recalculate();
  }

  /// Recalculate all totals.
  void _recalculate() {
    double subtotal = 0;
    double cgst = 0, sgst = 0, igst = 0;

    for (final item in state.items) {
      final lineTotal = item.quantity * item.unitPrice;
      subtotal += lineTotal;

      if (state.invoiceType == InvoiceTypeEnum.gst) {
        final gstAmount = lineTotal * item.gstPercent / 100;
        if (state.gstType == GstTypeEnum.intraState) {
          cgst += gstAmount / 2;
          sgst += gstAmount / 2;
        } else {
          igst += gstAmount;
        }
      }
    }

    final total = subtotal + cgst + sgst + igst - state.discountAmount;

    state = state.copyWith(
      subtotal: subtotal,
      cgstAmount: cgst,
      sgstAmount: sgst,
      igstAmount: igst,
      totalAmount: total,
    );
  }

  /// Submit invoice.
  Future<String?> submitInvoice(String createdBy) async {
    if (state.clientId == null || state.items.isEmpty) {
      state = state.copyWith(error: 'Select a client and add items');
      return null;
    }

    state = state.copyWith(isSubmitting: true, error: null);

    final result = await _repo.createInvoice(
      clientId: state.clientId!,
      clientName: state.clientName!,
      invoiceType: state.invoiceType,
      gstType: state.gstType,
      items: state.items,
      createdBy: createdBy,
      discountAmount: state.discountAmount,
      notes: state.notes,
    );

    return result.when(
      success: (invoice) {
        state = state.copyWith(isSubmitting: false);
        return invoice.invoiceId;
      },
      failure: (f) {
        state = state.copyWith(isSubmitting: false, error: f.message);
        return null;
      },
    );
  }
}
