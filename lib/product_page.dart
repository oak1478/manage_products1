import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'login_page.dart';

class ProductPage extends StatefulWidget {
  final String token;
  const ProductPage({super.key, required this.token});

  @override
  State<ProductPage> createState() => _ProductPageState();
}

class _ProductPageState extends State<ProductPage> {
  List<dynamic> _products = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchProducts();
  }

  Future<void> _fetchProducts() async {
  
    const String apiUrl = 'http://10.0.2.2:3000/api/products';
    try {
      final response = await http.get(
        Uri.parse(apiUrl),
        headers: {'Authorization': 'Bearer ${widget.token}'},
      );
      if (mounted) {
        if (response.statusCode == 200) {
          setState(() {
            _products = jsonDecode(response.body);
            _isLoading = false;
          });
        } else {
          _handleError('Failed to load products!');
        }
      }
    } catch (e) {
      _handleError(e.toString());
    }
  }

  
  Future<void> _deleteProduct(BuildContext context, int id) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Confirm Deletion'),
          content: const Text('Are you sure you want to delete this product?'),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Delete', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );

    if (confirmed == true && mounted) {
      final String apiUrl = 'http://10.0.2.2:3000/api/products/$id';
      try {
        final response = await http.delete(
          Uri.parse(apiUrl),
          headers: {'Authorization': 'Bearer ${widget.token}'},
        );
        if (mounted) {
          if (response.statusCode == 200) {
            _fetchProducts();
          } else {
            _handleError('Failed to delete product!');
          }
        }
      } catch (e) {
        _handleError(e.toString());
      }
    }
  }

  void _handleError(String message) {
    if (mounted) {
      setState(() { _isLoading = false; });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: Colors.red),
      );
    }
  }
  
  void _showProductDialog({Map<String, dynamic>? product}) {
    // ... (โค้ดส่วนนี้เหมือนเดิม) ...
    final nameController = TextEditingController(text: product?['product_name']);
    final typeController = TextEditingController(text: product?['product_type']);
    final priceController = TextEditingController(text: product?['price']?.toString());
    final unitController = TextEditingController(text: product?['unit']?.toString());

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(product == null ? 'Add Product' : 'Edit Product'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: nameController, decoration: InputDecoration(labelText: 'Name', border: OutlineInputBorder())),
                SizedBox(height: 8),
                TextField(controller: typeController, decoration: InputDecoration(labelText: 'Type', border: OutlineInputBorder())),
                SizedBox(height: 8),
                TextField(controller: priceController, decoration: InputDecoration(labelText: 'Price', border: OutlineInputBorder()), keyboardType: TextInputType.number),
                SizedBox(height: 8),
                TextField(controller: unitController, decoration: InputDecoration(labelText: 'Unit', border: OutlineInputBorder()), keyboardType: TextInputType.number),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                final body = jsonEncode({
                  'product_name': nameController.text,
                  'product_type': typeController.text,
                  'price': double.tryParse(priceController.text) ?? 0,
                  'unit': int.tryParse(unitController.text) ?? 0,
                });
                final headers = {
                  'Content-Type': 'application/json',
                  'Authorization': 'Bearer ${widget.token}',
                };

                try {
                  http.Response response;
                  if (product == null) {
                    response = await http.post(Uri.parse('http://10.0.2.2:3000/api/products'), headers: headers, body: body);
                  } else {
                    response = await http.put(Uri.parse('http://10.0.2.2:3000/api/products/${product['id']}'), headers: headers, body: body);
                  }
                  
                  if (mounted) {
                    Navigator.pop(context);
                    if (response.statusCode == 201 || response.statusCode == 200) {
                      _fetchProducts();
                    } else {
                      _handleError('Failed to save: ${response.body}');
                    }
                  }
                } catch (e) {
                  if (mounted) {
                    Navigator.pop(context);
                    _handleError(e.toString());
                  }
                }
              },
              child: Text('Save'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Products'),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: () {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (context) => const LoginPage()),
              );
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _products.isEmpty
              ? Center(
                  child: Text(
                    'No products found.\nTap the + button to add one!',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(8),
                  itemCount: _products.length,
                  itemBuilder: (context, index) {
                    final product = _products[index];
                    return Card(
                      margin: const EdgeInsets.symmetric(vertical: 6),
                      elevation: 2,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        title: Text(product['product_name'] ?? 'No name', style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text('Price: ${product['price']} | Unit: ${product['unit']}'),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(icon: const Icon(Icons.edit, color: Colors.blueAccent), onPressed: () => _showProductDialog(product: product)),
                            
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.redAccent),
                              onPressed: () => _deleteProduct(context, product['id']), // ส่ง context ไปด้วย
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showProductDialog,
        child: const Icon(Icons.add),
        tooltip: 'Add Product',
      ),
    );
  }
}