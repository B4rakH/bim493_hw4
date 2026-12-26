import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/product.dart';
import '../providers/product_provider.dart';

/// Adds a new product, or edits [product] when it is given.
/// Closes with `true` after a successful save.
class ProductFormScreen extends StatefulWidget {
  const ProductFormScreen({super.key, this.product, this.initialBarcode});

  final Product? product;
  final String? initialBarcode;

  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _barcode = TextEditingController();
  final _name = TextEditingController();
  final _category = TextEditingController();
  final _unitPrice = TextEditingController();
  final _taxRate = TextEditingController();
  final _price = TextEditingController();
  final _stock = TextEditingController();
  bool _saving = false;

  bool get _isEditing => widget.product != null;

  @override
  void initState() {
    super.initState();
    final product = widget.product;
    if (product == null) {
      _barcode.text = widget.initialBarcode ?? '';
    } else {
      _barcode.text = product.barcodeNo;
      _name.text = product.productName;
      _category.text = product.category;
      _unitPrice.text = product.unitPrice.toString();
      _taxRate.text = product.taxRate.toString();
      _price.text = product.price.toStringAsFixed(2);
      _stock.text = product.stockInfo?.toString() ?? '';
    }
  }

  @override
  void dispose() {
    _barcode.dispose();
    _name.dispose();
    _category.dispose();
    _unitPrice.dispose();
    _taxRate.dispose();
    _price.dispose();
    _stock.dispose();
    super.dispose();
  }

  /// Returns null if the text is not a price greater than 0.
  double? _parseUnitPrice() {
    final value = double.tryParse(_unitPrice.text.trim().replaceAll(',', '.'));
    return value != null && value.isFinite && value > 0 ? value : null;
  }

  /// Returns null if the text is not a whole number between 0 and 100.
  int? _parseTaxRate() {
    final value = int.tryParse(_taxRate.text.trim());
    return value != null && value >= 0 && value <= 100 ? value : null;
  }

  void _updatePrice(String _) {
    final unitPrice = _parseUnitPrice();
    final taxRate = _parseTaxRate();
    _price.text = unitPrice == null || taxRate == null
        ? ''
        : Product.calculatePrice(unitPrice, taxRate).toStringAsFixed(2);
  }

  String? _validateRequired(String? value) {
    return value!.trim().isEmpty ? 'This field is required' : null;
  }

  String? _validateUnitPrice(String? value) {
    return _validateRequired(value) ??
        (_parseUnitPrice() == null ? 'Enter a price greater than 0' : null);
  }

  String? _validateTaxRate(String? value) {
    return _validateRequired(value) ??
        (_parseTaxRate() == null
            ? 'Enter a whole number between 0 and 100'
            : null);
  }

  String? _validateStock(String? value) {
    if (value!.trim().isEmpty) return null;
    final stock = int.tryParse(value.trim());
    return stock == null || stock < 0 ? 'Stock must be 0 or more' : null;
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    final unitPrice = _parseUnitPrice()!;
    final taxRate = _parseTaxRate()!;
    final product = Product(
      barcodeNo: _barcode.text.trim(),
      productName: _name.text.trim(),
      category: _category.text.trim(),
      unitPrice: unitPrice,
      taxRate: taxRate,
      price: Product.calculatePrice(unitPrice, taxRate),
      stockInfo: int.tryParse(_stock.text.trim()),
    );

    final provider = context.read<ProductProvider>();
    String? error;
    try {
      if (_isEditing) {
        await provider.update(product);
      } else if (!await provider.add(product)) {
        error = 'A product with this barcode already exists';
      }
    } catch (_) {
      error = 'Could not save the product. Please try again.';
    }

    // Do nothing if the form was closed while saving.
    if (!mounted || !ModalRoute.of(context)!.isCurrent) return;
    if (error == null) {
      Navigator.pop(context, true);
    } else {
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(error)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? 'Edit Product' : 'Add Product')),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                autovalidateMode: AutovalidateMode.onUserInteractionIfError,
                child: Column(
                  spacing: 16,
                  children: [
                    TextFormField(
                      key: const Key('barcode'),
                      controller: _barcode,
                      readOnly: _isEditing,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: InputDecoration(
                        labelText: 'Barcode *',
                        helperText: _isEditing
                            ? 'The barcode cannot be changed'
                            : null,
                      ),
                      validator: _validateRequired,
                    ),
                    TextFormField(
                      key: const Key('name'),
                      controller: _name,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        labelText: 'Product name *',
                      ),
                      validator: _validateRequired,
                    ),
                    TextFormField(
                      key: const Key('category'),
                      controller: _category,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        labelText: 'Category *',
                      ),
                      validator: _validateRequired,
                    ),
                    TextFormField(
                      key: const Key('unitPrice'),
                      controller: _unitPrice,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Unit price *',
                        suffixText: '₺',
                      ),
                      onChanged: _updatePrice,
                      validator: _validateUnitPrice,
                    ),
                    TextFormField(
                      key: const Key('taxRate'),
                      controller: _taxRate,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Tax rate *',
                        suffixText: '%',
                      ),
                      onChanged: _updatePrice,
                      validator: _validateTaxRate,
                    ),
                    TextFormField(
                      key: const Key('price'),
                      controller: _price,
                      readOnly: true,
                      decoration: const InputDecoration(
                        labelText: 'Price',
                        helperText: 'Calculated from unit price and tax',
                        suffixText: '₺',
                      ),
                    ),
                    TextFormField(
                      key: const Key('stock'),
                      controller: _stock,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Stock (optional)',
                      ),
                      validator: _validateStock,
                    ),
                    Row(
                      spacing: 16,
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text('Cancel'),
                          ),
                        ),
                        Expanded(
                          child: FilledButton(
                            onPressed: _saving ? null : _save,
                            child: const Text('Save'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
