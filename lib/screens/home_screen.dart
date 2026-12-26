import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/product.dart';
import '../providers/product_provider.dart';
import 'product_form_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _openForm(BuildContext context, {Product? product}) async {
    final saved = await Navigator.push(
      context,
      MaterialPageRoute<bool>(
        builder: (_) => ProductFormScreen(product: product),
      ),
    );
    if (saved != true || !context.mounted) return;
    _showMessage(
      context,
      product == null ? 'Product added' : 'Product updated',
    );
  }

  Future<void> _delete(BuildContext context, Product product) async {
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
    if (confirmed != true || !context.mounted) return;

    await context.read<ProductProvider>().delete(product.barcodeNo);
    if (context.mounted) _showMessage(context, 'Product deleted');
  }

  @override
  Widget build(BuildContext context) {
    final products = context.watch<ProductProvider>().products;

    return Scaffold(
      appBar: AppBar(title: const Text('Products')),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Add product',
        onPressed: () => _openForm(context),
        child: const Icon(Icons.add),
      ),
      body: SafeArea(child: _buildGrid(context, products)),
    );
  }

  Widget _buildGrid(BuildContext context, List<Product> products) {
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
        mainAxisExtent: 90 + MediaQuery.textScalerOf(context).scale(100),
      ),
      itemCount: products.length,
      itemBuilder: (_, index) {
        final product = products[index];
        return _ProductCard(
          product: product,
          onEdit: () => _openForm(context, product: product),
          onDelete: () => _delete(context, product),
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
