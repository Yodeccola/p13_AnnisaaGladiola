import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../model/Product.dart';
import '../service/api_service.dart';

class AddProductScreen extends StatefulWidget {
  final Product? product;

  const AddProductScreen({
    super.key,
    this.product,
  });

  @override
  State<AddProductScreen> createState() =>
      _AddProductScreenState();
}

class _AddProductScreenState
    extends State<AddProductScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _descriptionController =
      TextEditingController();
  final _priceController = TextEditingController();
  final _stockController = TextEditingController();

  File? imageFile;
  Uint8List? _webImageBytes;

  bool _isLoading = false;
  bool _isImageChanged = false;

  final ImagePicker picker = ImagePicker();

  @override
  void initState() {
    super.initState();

    if (widget.product != null) {
      _nameController.text =
          widget.product!.name;
      _descriptionController.text =
          widget.product!.descriptions ?? '';
      _priceController.text =
          widget.product!.price.toString();
      _stockController.text =
          widget.product!.stock.toString();
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _stockController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final XFile? image =
          await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );

      if (image != null) {
        if (kIsWeb) {
          final bytes =
              await image.readAsBytes();

          setState(() {
            _webImageBytes = bytes;
            imageFile = null;
            _isImageChanged = true;
          });
        } else {
          setState(() {
            imageFile = File(image.path);
            _webImageBytes = null;
            _isImageChanged = true;
          });
        }
      }
    } catch (e) {
      _showSnackBar(
        "Gagal memilih gambar: $e",
        Colors.red,
      );
    }
  }

  Future<void> _takePhoto() async {
    try {
      final XFile? image =
          await picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 80,
      );

      if (image != null) {
        setState(() {
          imageFile = File(image.path);
          _webImageBytes = null;
          _isImageChanged = true;
        });
      }
    } catch (e) {
      _showSnackBar(
        'Gagal mengambil foto: $e',
        Colors.red,
      );
    }
  }

  void _removeImage() {
    setState(() {
      imageFile = null;
      _webImageBytes = null;
      _isImageChanged = true;
    });
  }

  Widget _buildImagePreview() {
    if (kIsWeb &&
        _webImageBytes != null) {
      return Image.memory(
        _webImageBytes!,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
      );
    }

    if (imageFile != null) {
      return Image.file(
        imageFile!,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
      );
    }

    if (!_isImageChanged &&
        widget.product?.imageUrl != null &&
        widget.product!.imageUrl!
            .isNotEmpty) {
      return Image.network(
        widget.product!.imageUrl!,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        errorBuilder:
            (
              context,
              error,
              stackTrace,
            ) {
              return const Column(
                mainAxisAlignment:
                    MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.broken_image,
                    size: 50,
                    color: Colors.grey,
                  ),
                  SizedBox(height: 8),
                  Text(
                    "Gagal memuat gambar",
                    style: TextStyle(
                      color: Colors.grey,
                    ),
                  ),
                ],
              );
            },
      );
    }

    return const Column(
      mainAxisAlignment:
          MainAxisAlignment.center,
      children: [
        Icon(
          Icons.add_photo_alternate,
          size: 50,
          color: Colors.grey,
        ),
        SizedBox(height: 8),
        Text(
          "Tap untuk pilih gambar",
          style: TextStyle(
            color: Colors.grey,
          ),
        ),
      ],
    );
  }

  void _showImagePickerDialog() {
    showModalBottomSheet(
      context: context,
      shape:
          const RoundedRectangleBorder(
            borderRadius:
                BorderRadius.vertical(
                  top: Radius.circular(20),
                ),
          ),
      builder:
          (context) => SafeArea(
            child: Column(
              mainAxisSize:
                  MainAxisSize.min,
              children: [
                const SizedBox(
                  height: 8,
                ),

                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey,
                    borderRadius:
                        BorderRadius.circular(
                          2,
                        ),
                  ),
                ),

                ListTile(
                  leading: const Icon(
                    Icons.photo_library,
                    color: Colors.blue,
                  ),
                  title: const Text(
                    "Pilih dari Galeri",
                  ),
                  onTap: () {
                    Navigator.pop(
                      context,
                    );
                    _pickImage();
                  },
                ),

                ListTile(
                  leading: const Icon(
                    Icons.camera_alt,
                    color: Colors.green,
                  ),
                  title: const Text(
                    'Ambil Foto',
                  ),
                  onTap: () {
                    Navigator.pop(
                      context,
                    );
                    _takePhoto();
                  },
                ),

                if (imageFile != null ||
                    _webImageBytes !=
                        null ||
                    (widget.product
                                ?.imageUrl !=
                            null &&
                        !_isImageChanged))
                  ListTile(
                    leading:
                        const Icon(
                          Icons.delete,
                          color: Colors.red,
                        ),
                    title: const Text(
                      "Hapus Gambar",
                      style: TextStyle(
                        color:
                            Colors.red,
                      ),
                    ),
                    onTap: () {
                      Navigator.pop(
                        context,
                      );
                      _removeImage();
                    },
                  ),
              ],
            ),
          ),
    );
  }

  void _showSnackBar(
    String message,
    Color color,
  ) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
        duration: const Duration(
          seconds: 3,
        ),
      ),
    );
  }

  Future<void> _saveProduct() async {
    if (!_formKey.currentState!
        .validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final int price = int.parse(
        _priceController.text,
      );

      final int stock = int.parse(
        _stockController.text,
      );

      final String descriptions =
          _descriptionController.text
              .trim();

      if (widget.product == null) {
        final newProduct =
            await ApiService
                .createProduct(
                  name:
                      _nameController.text
                          .trim(),
                  descriptions:
                      descriptions,
                  price: price,
                  stock: stock,
                );

        if (kIsWeb &&
            _webImageBytes != null) {
          await ApiService
              .uploadImage(
                newProduct.id,
                _webImageBytes,
              );
        } else if (imageFile != null) {
          await ApiService
              .uploadImage(
                newProduct.id,
                imageFile,
              );
        }

        if (mounted) {
          _showSnackBar(
            "Produk berhasil ditambahkan",
            Colors.green,
          );

          Navigator.pop(
            context,
            true,
          );
        }
      } else {
        await ApiService.updateProduct(
          id: widget.product!.id,
          name:
              _nameController.text
                  .trim(),
          descriptions:
              descriptions,
          price: price,
          stock: stock,
        );

        if (_isImageChanged) {
          if (kIsWeb &&
              _webImageBytes != null) {
            await ApiService
                .uploadImage(
                  widget.product!.id,
                  _webImageBytes,
                );
          } else if (imageFile !=
              null) {
            await ApiService
                .uploadImage(
                  widget.product!.id,
                  imageFile,
                );
          }
        }

        if (mounted) {
          _showSnackBar(
            "Produk berhasil diperbarui",
            Colors.green,
          );

          Navigator.pop(
            context,
            true,
          );
        }
      }
    } catch (e) {
      if (mounted) {
        _showSnackBar(
          "Gagal menyimpan produk: $e",
          Colors.red,
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(
    BuildContext context,
  ) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.product == null
              ? "Tambah Produk"
              : "Edit Produk",
        ),
        backgroundColor:
            Colors.blue,
        foregroundColor:
            Colors.white,
      ),
      body:
          _isLoading
              ? const Center(
                child:
                    CircularProgressIndicator(),
              )
              : Form(
                key: _formKey,
                child: ListView(
                  padding:
                      const EdgeInsets.all(
                        16,
                      ),
                  children: [
                    GestureDetector(
                      onTap:
                          _showImagePickerDialog,
                      child: Container(
                        height: 200,
                        decoration:
                            BoxDecoration(
                              color:
                                  Colors
                                      .grey[200],
                              borderRadius:
                                  BorderRadius.circular(
                                    12,
                                  ),
                              border: Border.all(
                                color:
                                    Colors
                                        .grey,
                              ),
                            ),
                        child: ClipRRect(
                          borderRadius:
                              BorderRadius.circular(
                                12,
                              ),
                          child:
                              _buildImagePreview(),
                        ),
                      ),
                    ),

                    const SizedBox(
                      height: 16,
                    ),

                    TextFormField(
                      controller:
                          _nameController,
                      decoration:
                          const InputDecoration(
                            labelText:
                                "Nama Produk *",
                            border:
                                OutlineInputBorder(),
                            prefixIcon:
                                Icon(
                                  Icons
                                      .label,
                                ),
                          ),
                      validator:
                          (value) =>
                              value ==
                                          null ||
                                      value
                                          .trim()
                                          .isEmpty
                                  ? "Nama produk tidak boleh kosong"
                                  : null,
                    ),

                    const SizedBox(
                      height: 16,
                    ),

                    TextFormField(
                      controller:
                          _descriptionController,
                      maxLines: 3,
                      decoration:
                          const InputDecoration(
                            labelText:
                                "Deskripsi",
                            border:
                                OutlineInputBorder(),
                            prefixIcon:
                                Icon(
                                  Icons
                                      .description,
                                ),
                          ),
                    ),

                    const SizedBox(
                      height: 16,
                    ),

                    TextFormField(
                      controller:
                          _priceController,
                      keyboardType:
                          TextInputType
                              .number,
                      decoration:
                          const InputDecoration(
                            labelText:
                                "Harga *",
                            border:
                                OutlineInputBorder(),
                            prefixIcon:
                                Icon(
                                  Icons
                                      .attach_money,
                                ),
                            prefixText:
                                'Rp ',
                          ),
                      validator:
                          (value) =>
                              value ==
                                          null ||
                                      int.tryParse(
                                            value,
                                          ) ==
                                          null ||
                                      int.parse(
                                            value,
                                          ) <=
                                          0
                                  ? "Masukkan harga yang valid"
                                  : null,
                    ),

                    const SizedBox(
                      height: 16,
                    ),

                    TextFormField(
                      controller:
                          _stockController,
                      keyboardType:
                          TextInputType
                              .number,
                      decoration:
                          const InputDecoration(
                            labelText:
                                "Stok *",
                            border:
                                OutlineInputBorder(),
                            prefixIcon:
                                Icon(
                                  Icons
                                      .inventory,
                                ),
                          ),
                      validator:
                          (value) =>
                              value ==
                                          null ||
                                      int.tryParse(
                                            value,
                                          ) ==
                                          null ||
                                      int.parse(
                                            value,
                                          ) <
                                          0
                                  ? "Masukkan stok yang valid"
                                  : null,
                    ),

                    const SizedBox(
                      height: 24,
                    ),

                    ElevatedButton(
                      onPressed:
                          _saveProduct,
                      style:
                          ElevatedButton.styleFrom(
                            backgroundColor:
                                Colors.blue,
                            foregroundColor:
                                Colors.white,
                            padding:
                                const EdgeInsets.symmetric(
                                  vertical:
                                      16,
                                ),
                          ),
                      child: Text(
                        widget.product ==
                                null
                            ? "Simpan Produk"
                            : "Update Produk",
                      ),
                    ),
                  ],
                ),
              ),
    );
  }
}
