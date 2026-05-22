class Product {
  final String id;
  final String title;
  final String description;
  final String price;
  final String image;
  final String category;

  Product({
    required this.id,
    required this.title,
    required this.description,
    required this.price,
    required this.image,
    required this.category,
  });
}

// Dummy data for our Dukan App
final List<Product> dukanProducts = [
  Product(
    id: '1',
    title: 'Modern Leather Watch',
    description: 'A premium leather watch with a minimalist design. Perfect for every occasion.',
    price: '\$129.00',
    image: 'https://images.unsplash.com/photo-1523275335684-37898b6baf30?w=500&auto=format&fit=crop&q=60',
    category: 'Electronics',
  ),
  Product(
    id: '2',
    title: 'Urban Canvas Sneakers',
    description: 'Built for comfort and durability. These sneakers are made for the modern explorer.',
    price: '\$85.00',
    image: 'https://images.unsplash.com/photo-1542291026-7eec264c27ff?w=500&auto=format&fit=crop&q=60',
    category: 'Fashion',
  ),
  Product(
    id: '3',
    title: 'Smart Noise-Canceling Buds',
    description: 'Experience pure sound without the noise. 24-hour battery life and high-fidelity audio.',
    price: '\$199.00',
    image: 'https://images.unsplash.com/photo-1505740420928-5e560c06d30e?w=500&auto=format&fit=crop&q=60',
    category: 'Electronics',
  ),
  Product(
    id: '4',
    title: 'Cotton Pocket Tee',
    description: 'A classic staple for your wardrobe. Soft, breathable, and pre-shrunk cotton.',
    price: '\$25.00',
    image: 'https://images.unsplash.com/photo-1521572163474-6864f9cf17ab?w=500&auto=format&fit=crop&q=60',
    category: 'Fashion',
  ),
];
