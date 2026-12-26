import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/product.dart';
import '../providers/product_provider.dart';
import 'product_form_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _barcode = TextEditingController();
  String? _searchError;

  @override
  void dispose() {
    _barcode.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  /// Closes the keyboard so it does not reopen after a dialog or form.
  void _closeKeyboard() => FocusManager.instance.primaryFocus?.unfocus();

  Future<void> _search() async {
    final barcode = _barcode.text;
    if (barcode.isEmpty) {
      setState(() => _searchError = 'Please enter a barcode');
      return;
    }

    _closeKeyboard();
    final bool found;
    try {
      found = await context.read<ProductProvider>().search(barcode);
    } catch (_) {
      if (mounted) {
        _showMessage('Could not search products. Please try again.');
      }
      return;
    }
    if (found || !mounted) return;

    final addNew = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        scrollable: true,
        content: const Text(
          'Product not found. Would you like to add a new product?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('No'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Yes'),
          ),
        ],
      ),
    );
    if (addNew == true && mounted) await _openForm(initialBarcode: barcode);
  }

  Future<void> _showAll() async {
    _barcode.clear();
    try {
      await context.read<ProductProvider>().clearSearch();
    } catch (_) {
      if (mounted) _showMessage('Could not load products. Please try again.');
    }
  }

  Future<void> _openForm({Product? product, String? initialBarcode}) async {
    _closeKeyboard();
    final saved = await Navigator.push(
      context,
      MaterialPageRoute<bool>(
        builder: (_) =>
            ProductFormScreen(product: product, initialBarcode: initialBarcode),
      ),
    );
    if (saved != true || !mounted) return;
    if (product == null) _barcode.clear();
    _showMessage(product == null ? 'Product added' : 'Product updated');
  }

  Future<void> _delete(Product product) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        scrollable: true,
        title: const Text('Delete product'),
        content: Text(
          'Delete "${product.productName}"? This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final provider = context.read<ProductProvider>();
    try {
      await provider.delete(product.barcodeNo);
    } catch (_) {
      if (mounted) {
        _showMessage('Could not delete the product. Please try again.');
      }
      return;
    }
    if (!mounted) return;
    if (provider.searchedBarcode == null) _barcode.clear();
    _showMessage('Product deleted');
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProductProvider>();

    return Scaffold(
      // The search bar is at the top, so the keyboard never covers it.
      resizeToAvoidBottomInset: false,
      appBar: AppBar(title: const Text('Products')),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Add product',
        onPressed: _openForm,
        child: const Icon(Icons.add),
      ),
      body: SafeArea(
        child: Column(
          children: [
            _buildSearchBar(),
            if (provider.searchedBarcode != null)
              TextButton.icon(
                onPressed: _showAll,
                icon: const Icon(Icons.clear),
                label: const Text('Show all products'),
              ),
            Expanded(child: _buildGrid(provider.products)),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          Expanded(
            child: TextField(
              key: const Key('search'),
              controller: _barcode,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.search,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                labelText: 'Barcode',
                errorText: _searchError,
              ),
              onChanged: (_) {
                if (_searchError != null) setState(() => _searchError = null);
              },
              onSubmitted: (_) => _search(),
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 56)),
            onPressed: _search,
            child: const Text('Search'),
          ),
        ],
      ),
    );
  }

  Widget _buildGrid(List<Product> products) {
    if (products.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text(
            'No products yet. Tap + to add one.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return GridView.builder(
      // Extra space at the bottom keeps the last card clear of the + button.
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
      gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 400,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        // Cards grow with the system font size.
        mainAxisExtent: 70 + MediaQuery.textScalerOf(context).scale(14) * 7.2,
      ),
      itemCount: products.length,
      itemBuilder: (_, index) {
        final product = products[index];
        return _ProductCard(
          product: product,
          onEdit: () => _openForm(product: product),
          onDelete: () => _delete(product),
        );
      },
    );
  }
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({
    required this.product,
    required this.onEdit,
    required this.onDelete,
  });

  final Product product;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  Widget _line(String text, [TextStyle? style]) {
    return Text(
      text,
      style: style,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _line(product.productName, theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            _line('Barcode: ${product.barcodeNo}'),
            _line('Category: ${product.category}'),
            _line('Stock: ${product.stockInfo ?? 'Not specified'}'),
            const Spacer(),
            Row(
              children: [
                Expanded(
                  child: _line(
                    '₺${product.price.toStringAsFixed(2)}',
                    theme.textTheme.titleLarge?.copyWith(
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Edit',
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit),
                ),
                IconButton(
                  tooltip: 'Delete',
                  onPressed: onDelete,
                  color: theme.colorScheme.error,
                  icon: const Icon(Icons.delete),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
