import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';

class Product {
  int? id;
  String name;
  int quantity;
  double price;

  Product({this.id, required this.name, required this.quantity, required this.price});

  factory Product.fromRow(Map<String, dynamic> row) {
    return Product(
      id: row['id'],
      name: row['name'],
      quantity: row['quantity'],
      price: row['price'],
    );
  }
}

class DatabaseHelper {
  static Database? _database;
  static final DatabaseHelper instance = DatabaseHelper._privateConstructor();
  DatabaseHelper._privateConstructor();

  Future<Database> get database async {
    if (_database != null) return _database!;
    Directory dir = await getApplicationDocumentsDirectory();
    String path = join(dir.path, "products.db");
    _database = await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute(
          "CREATE TABLE products(id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT, quantity INTEGER, price REAL)",
        );
      },
    );
    return _database!;
  }

  Future<int> insertProduct(Product product) async {
    Database db = await instance.database;
    return await db.insert('products', {
      'name': product.name,
      'quantity': product.quantity,
      'price': product.price,
    });
  }

  Future<List<Product>> readAllProducts() async {
    Database db = await instance.database;
    final records = await db.query('products');
    return records.map((record) => Product.fromRow(record)).toList();
  }
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});
  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _quantityController = TextEditingController();
  final _priceController = TextEditingController();
  List<Product> _products = [];

  @override
  void initState() {
    super.initState();
    _refreshProducts();
  }

  Future<void> _refreshProducts() async {
    final products = await DatabaseHelper.instance.readAllProducts();
    setState(() {
      _products = products;
    });
  }

  double get totalStockValue {
    return _products.fold(0, (sum, product) => sum + (product.quantity * product.price));
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Product Inventory Tracker',
      home: Scaffold(
        appBar: AppBar(
          title: const Text('Product Inventory Tracker'),
          backgroundColor: const Color.fromARGB(255, 255, 175, 2),
        ),
        backgroundColor: const Color.fromARGB(255, 243, 242, 225),
        body: Padding(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Enter product name',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) =>
                      value == null || value.isEmpty ? 'Please enter the product name' : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _quantityController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Enter product quantity',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) =>
                      value == null || value.isEmpty ? 'Please enter the product quantity' : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _priceController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Enter product price',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) =>
                      value == null || value.isEmpty ? 'Please enter the product price' : null,
                ),
                const SizedBox(height: 10),
                ElevatedButton(
                  onPressed: () async {
                    if (_formKey.currentState!.validate()) {
                      final product = Product(
                        name: _nameController.text,
                        quantity: int.parse(_quantityController.text),
                        price: double.parse(_priceController.text),
                      );
                      await DatabaseHelper.instance.insertProduct(product);
                      _nameController.clear();
                      _quantityController.clear();
                      _priceController.clear();
                      await _refreshProducts();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Product Details Saved')),
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color.fromARGB(255, 255, 132, 31),
                    foregroundColor: Colors.black,
                  ),
                  child: const Text('Add Product'),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: _products.isEmpty
                      ? const Center(child: Text('No products found'))
                      : ListView.builder(
                          itemCount: _products.length,
                          itemBuilder: (context, index) {
                            final p = _products[index];
                            return ListTile(
                              leading: CircleAvatar(
                                backgroundColor: p.quantity < 5 ? Colors.red : Colors.blue,
                                child: Text(p.name[0]),
                              ),
                              title: Text(p.name),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Quantity: ${p.quantity}, Price: ${p.price.toStringAsFixed(2)}'),
                                  if (p.quantity < 5)
                                    const Text('Low Stock!',
                                        style: TextStyle(color: Colors.red)),
                                ],
                              ),
                            );
                          },
                        ),
                ),
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Text(
                    'Total Stock Value: ${totalStockValue.toStringAsFixed(2)}',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                )
              ],
            ),
          ),
        ),
      ),
    );
  }
}