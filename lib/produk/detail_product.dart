import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'add_product.dart';
import '../model/Product.dart';
import '../service/api_service.dart';

class ProductDetailScreen extends StatefulWidget {
  final Product product;
  const ProductDetailScreen({super.key, required this.product});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  late Product _product;
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    _product = widget.product;
  }

  Future<void> _refreshProduct() async {
    try {
      final refreshedProduct = await ApiService.getProductById(_product.id);
      if (mounted) {
        setState(() { _product = refreshedProduct; });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Gagal refresh: $e"), backgroundColor: Colors.red));
      }
    }
  }

  Future<void> _reduceStock() async {
    final controller = TextEditingController();
    final quantity = await showDialog<int>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Kurangi Stok'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("Masukkan jumlah produk yang akan dikurangi:"),
            const SizedBox(height: 16),
            TextField(controller: controller, keyboardType: TextInputType.number, autofocus: true, decoration: const InputDecoration(labelText: "Jumlah", border: OutlineInputBorder())),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, null), child: const Text('Batal')),
          TextButton(
            onPressed: () {
              final value = int.tryParse(controller.text);
              if (value != null && value > 0) {
                Navigator.pop(dialogContext, value);
              } else {
                ScaffoldMessenger.of(dialogContext).showSnackBar(const SnackBar(content: Text('Masukkan jumlah yang valid'), duration: Duration(seconds: 2)));
              }
            },
            child: const Text("Kurangi", style: TextStyle(color: Colors.orange)),
          ),
        ],
      ),
    );

    if (quantity == null || quantity <= 0) return;
    if (_product.stock < quantity) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Stok tidak mencukupi! Tersisa: ${_product.stock}'), backgroundColor: Colors.red));
      return;
    }

    setState(() { _isProcessing = true; });
    try {
      final updatedProduct = await ApiService.reduceStock(_product.id, quantity);
      if (mounted) {
        setState(() { _product = updatedProduct; });
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Stok berhasil dikurangi sebanyak $quantity"), backgroundColor: Colors.green));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Gagal mengurangi stok: $e"), backgroundColor: Colors.red));
    } finally {
      if (mounted) setState(() { _isProcessing = false; });
    }
  }

  Future<void> _deleteProduct() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Hapus Produk"),
        content: Text("Apakah Anda yakin ingin menghapus \"${_product.name}\"?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Batal")),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text("Hapus", style: TextStyle(color: Colors.red))),
        ],
      ),
    );

    if (confirm != true) return;
    setState(() { _isProcessing = true; });
    try {
      await ApiService.deleteProduct(_product.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Produk berhasil dihapus"), backgroundColor: Colors.green));
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        setState(() { _isProcessing = false; });
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Gagal menghapus produk: $e"), backgroundColor: Colors.red));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_product.name),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        actions: [
          IconButton(icon: const Icon(Icons.edit), onPressed: _isProcessing ? null : () async {
            final res = await Navigator.push(context, MaterialPageRoute(builder: (context) => AddProductScreen(product: _product)));
            if (res == true) _refreshProduct();
          }),
          IconButton(icon: const Icon(Icons.delete), onPressed: _isProcessing ? null : _deleteProduct),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refreshProduct,
        child: _isProcessing
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _product.imageUrl != null && _product.imageUrl!.isNotEmpty
                        ? CachedNetworkImage(imageUrl: _product.imageUrl!, height: 300, width: double.infinity, fit: BoxFit.cover, placeholder: (c, u) => const Center(child: CircularProgressIndicator()), errorWidget: (c, u, e) => const Icon(Icons.broken_image, size: 50))
                        : Container(height: 300, width: double.infinity, color: Colors.grey[200], child: const Icon(Icons.image, size: 100)),
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_product.name, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          Text(_product.formattedPrice, style: const TextStyle(fontSize: 28, color: Colors.green, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(color: _product.stockColor.withOpacity(0.1), borderRadius: BorderRadius.circular(8), border: Border.all(color: _product.stockColor)),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.inventory, color: _product.stockColor, size: 20),
                                const SizedBox(width: 8),
                                Text('${_product.stockStatus} (${_product.stock} pcs)', style: TextStyle(color: _product.stockColor, fontWeight: FontWeight.w500)),
                              ],
                            ),
                          ),
                          const SizedBox(height: 24),
                          const Text("Deskripsi", style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                          const SizedBox(height: 8),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(color: Colors.grey[100], borderRadius: BorderRadius.circular(8)),
                            child: Text(_product.descriptions != null && _product.descriptions!.isNotEmpty ? _product.descriptions! : 'Tidak ada deskripsi', style: const TextStyle(fontSize: 16, height: 1.5)),
                          ),
                          const SizedBox(height: 24),
                          ElevatedButton.icon(
                            onPressed: _product.stock > 0 ? _reduceStock : null,
                            icon: const Icon(Icons.remove_shopping_cart),
                            label: const Text("Kurangi Stok"),
                            style: ElevatedButton.styleFrom(backgroundColor: Colors.orange, foregroundColor: Colors.white, minimumSize: const Size(double.infinity, 48)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}