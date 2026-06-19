import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../model/Product.dart';

class ApiService {
  static const String baseUrl = 'https://example.com';
  static const String _storageKey = 'cached_products';

  // Data awal saat aplikasi pertama kali dibuka oleh Dosen
  static const String _defaultJsonData = '''
  [
    {
      "id": 1,
      "name": "Mie Goreng",
      "descriptions": "Mie instan goreng lezat dan gurih",
      "price": 4000,
      "stock": 50,
      "image_url": "assets/mie.png", 
      "created_at": "2026-06-19T21:00:00Z",
      "updated_at": "2026-06-19T21:00:00Z"
    },
    {
      "id": 2,
      "name": "Sapu Lidi",
      "descriptions": "Sapu lidi tebal kualitas super",
      "price": 152000,
      "stock": 20,
      "image_url": "assets/sapulidi.png",
      "created_at": "2026-06-19T21:00:00Z",
      "updated_at": "2026-06-19T21:00:00Z"
    }
    {
      "id": 3,
      "name": "Uang Tip Dollar 50",
      "descriptions": "Dapet tip mantap dari guest di tempat kerja wkwk",
      "price": 820000,
      "stock": 1,
      "image_url": "assets/dollar.jpeg",
      "created_at": "2026-06-20T00:00:00Z",
      "updated_at": "2026-06-20T00:00:00Z"
    },
    {
      "id": 4,
      "name": "Mantan Pacar Baru",
      "descriptions": "Baru aja mutusin aku hihihihihi, status: limited edition",
      "price": 99999999,
      "stock": 0,
      "image_url": "assets/mantan.jpeg",
      "created_at": "2026-06-20T00:00:00Z",
      "updated_at": "2026-06-20T00:00:00Z"
    }
  ]
  ''';

  // Fungsi internal untuk membaca dari database lokal browser
  static Future<List<dynamic>> _loadRawProducts() async {
    final prefs = await SharedPreferences.getInstance();
    final String? localData = prefs.getString(_storageKey);
    if (localData == null) {
      await prefs.setString(_storageKey, _defaultJsonData);
      return json.decode(_defaultJsonData);
    }
    return json.decode(localData);
  }

  // Fungsi internal untuk menyimpan ke database lokal browser
  static Future<void> _saveRawProducts(List<dynamic> rawList) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, json.encode(rawList));
  }

  // READ ALL
  static Future<List<Product>> getProducts() async {
    await Future.delayed(const Duration(milliseconds: 400));
    final rawList = await _loadRawProducts();
    return rawList.map((data) => Product.fromJson(data)).toList();
  }

  // READ DETAIL
  static Future<Product> getProductById(int id) async {
    final rawList = await _loadRawProducts();
    final item = rawList.firstWhere((p) => p['id'] == id);
    return Product.fromJson(item);
  }

  // CREATE
  static Future<Product> createProduct({
    required String name,
    String? descriptions,
    required int price,
    required int stock,
  }) async {
    final rawList = await _loadRawProducts();
    int newId = 1;
    if (rawList.isNotEmpty) {
      newId = (rawList.map((p) => p['id'] as int).reduce((a, b) => a > b ? a : b)) + 1;
    }

    final newProductMap = {
      'id': newId,
      'name': name,
      'descriptions': descriptions,
      'price': price,
      'stock': stock,
      'image_url': "https://unsplash.com",
      'created_at': DateTime.now().toIso8601String(),
      'updated_at': DateTime.now().toIso8601String(),
    };

    rawList.add(newProductMap);
    await _saveRawProducts(rawList);
    return Product.fromJson(newProductMap);
  }

  // UPDATE
  static Future<void> updateProduct({
    required int id,
    required String name,
    String? descriptions,
    required int price,
    required int stock,
  }) async {
    final rawList = await _loadRawProducts();
    final index = rawList.indexWhere((p) => p['id'] == id);
    if (index != -1) {
      rawList[index]['name'] = name;
      rawList[index]['descriptions'] = descriptions;
      rawList[index]['price'] = price;
      rawList[index]['stock'] = stock;
      rawList[index]['updated_at'] = DateTime.now().toIso8601String();
      await _saveRawProducts(rawList);
    }
  }

  // DELETE
  static Future<void> deleteProduct(int id) async {
    final rawList = await _loadRawProducts();
    rawList.removeWhere((p) => p['id'] == id);
    await _saveRawProducts(rawList);
  }

  // REDUCE STOCK
  static Future<Product> reduceStock(int id, int quantity) async {
    final rawList = await _loadRawProducts();
    final index = rawList.indexWhere((p) => p['id'] == id);
    if (index != -1) {
      int currentStock = rawList[index]['stock'] ?? 0;
      rawList[index]['stock'] = currentStock - quantity;
      rawList[index]['updated_at'] = DateTime.now().toIso8601String();
      await _saveRawProducts(rawList);
      return Product.fromJson(rawList[index]);
    }
    throw Exception('Produk tidak ditemukan');
  }

  // UPLOAD IMAGE SIMULATION
  static Future<void> uploadImage(int productId, dynamic imageInput) async {
    await Future.delayed(const Duration(milliseconds: 300));
    // Simulasi penyimpanan berhasil di browser
  }
}
