import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'models.dart';

/// Built-in sample catalogue (prices in THB). Shown until an admin imports
/// products into Firestore; after that the cloud list is used.
const List<Product> kSampleProducts = [
  // ───────────────────────── Smartphones (15) ─────────────────────────
  Product(
    id: 'iphone-18-pro-max',
    brand: 'Apple',
    name: 'Apple iPhone 18 Pro Max',
    category: Category.phone,
    price: 59900,
    stock: 8,
    featured: true,
    chips: ['A20 Pro', '12GB', '256GB', '6.9" OLED'],
    specs: {
      'Chip': 'Apple A20 Pro',
      'Memory': '12GB',
      'Display': '6.9" Super Retina XDR, 120Hz',
      'Camera': 'Triple 48MP system',
      'Battery': 'All-day battery, fast charging',
      'Warranty': '1 year brand warranty',
    },
    variants: [Variant('256GB'), Variant('512GB', 9000), Variant('1TB', 21000)],
    description:
        'Apple\'s biggest, most capable iPhone: pro camera system, titanium build and the longest battery life in the line-up.',
    rating: 4.5,
    reviews: 20,
    accent: Color(0xFF60A5FA),
    accent2: Color(0xFF8B5CF6),
  ),
  Product(
    id: 'galaxy-s26-ultra',
    brand: 'Samsung',
    name: 'Samsung Galaxy S26 Ultra',
    category: Category.phone,
    price: 52900,
    oldPrice: 56900,
    stock: 10,
    featured: true,
    chips: ['Snapdragon Elite', '12GB', '256GB', '6.9" AMOLED'],
    specs: {
      'Chip': 'Snapdragon 8 Elite class',
      'Memory': '12GB',
      'Display': '6.9" Dynamic AMOLED 2X, 120Hz',
      'Camera': '200MP main + telephoto zoom',
      'Battery': '5,000 mAh, 45W charging',
      'Warranty': '1 year brand warranty',
    },
    variants: [Variant('256GB'), Variant('512GB', 6000), Variant('1TB', 15000)],
    description:
        'Samsung\'s flagship with built-in S Pen, a bright anti-glare display and a 200MP camera for zoom shots.',
    rating: 4.7,
    reviews: 57,
    accent: Color(0xFF22D3EE),
    accent2: Color(0xFF6366F1),
  ),
  Product(
    id: 'iphone-18-pro',
    brand: 'Apple',
    name: 'Apple iPhone 18 Pro',
    category: Category.phone,
    price: 52900,
    stock: 9,
    chips: ['A20 Pro', '12GB', '256GB', '6.3" OLED'],
    specs: {
      'Chip': 'Apple A20 Pro',
      'Memory': '12GB',
      'Display': '6.3" Super Retina XDR, 120Hz',
      'Camera': 'Triple 48MP system',
      'Battery': 'All-day battery, fast charging',
      'Warranty': '1 year brand warranty',
    },
    variants: [Variant('256GB'), Variant('512GB', 9000), Variant('1TB', 21000)],
    description:
        'Pro performance and camera in a compact body that fits one-handed use.',
    rating: 4.9,
    reviews: 94,
    accent: Color(0xFFA78BFA),
    accent2: Color(0xFF38BDF8),
  ),
  Product(
    id: 'galaxy-s26-plus',
    brand: 'Samsung',
    name: 'Samsung Galaxy S26+',
    category: Category.phone,
    price: 38900,
    stock: 12,
    chips: ['Exynos', '12GB', '256GB', '6.7" AMOLED'],
    specs: {
      'Chip': 'Samsung flagship chipset',
      'Memory': '12GB',
      'Display': '6.7" Dynamic AMOLED 2X, 120Hz',
      'Camera': '50MP main + ultra-wide + telephoto',
      'Battery': '4,900 mAh, 45W charging',
      'Warranty': '1 year brand warranty',
    },
    variants: [Variant('256GB'), Variant('512GB', 5000)],
    description:
        'Large, smooth display and flagship cameras without the Ultra price.',
    rating: 4.6,
    reviews: 131,
    accent: Color(0xFF34D399),
    accent2: Color(0xFF3B82F6),
  ),
  Product(
    id: 'pixel-11-pro',
    brand: 'Google',
    name: 'Google Pixel 11 Pro',
    category: Category.phone,
    price: 41900,
    stock: 7,
    featured: true,
    chips: ['Tensor G6', '16GB', '256GB', '6.3" LTPO OLED'],
    specs: {
      'Chip': 'Google Tensor G6',
      'Memory': '16GB',
      'Display': '6.3" LTPO OLED, 120Hz',
      'Camera': 'Triple rear camera with AI editing',
      'Battery': 'All-day battery, wireless charging',
      'Warranty': '1 year brand warranty',
    },
    variants: [Variant('256GB'), Variant('512GB', 8000)],
    description:
        'Google\'s best camera and the cleanest Android experience, with seven years of updates.',
    rating: 4.8,
    reviews: 168,
    accent: Color(0xFFFBBF24),
    accent2: Color(0xFF22D3EE),
  ),
  Product(
    id: 'xiaomi-17-ultra',
    brand: 'Xiaomi',
    name: 'Xiaomi 17 Ultra',
    category: Category.phone,
    price: 39900,
    stock: 6,
    chips: ['Snapdragon Elite', '16GB', '512GB', '6.7" AMOLED'],
    specs: {
      'Chip': 'Snapdragon 8 Elite class',
      'Memory': '16GB',
      'Display': '6.7" LTPO AMOLED, 120Hz',
      'Camera': 'Leica-tuned 1" main camera',
      'Battery': 'Large battery, 90W wired charging',
      'Warranty': '1 year brand warranty',
    },
    variants: [Variant('512GB'), Variant('1TB', 7000)],
    description:
        'A camera-first flagship co-engineered with Leica, with very fast charging.',
    rating: 4.5,
    reviews: 25,
    accent: Color(0xFFF97316),
    accent2: Color(0xFFEF4444),
  ),
  Product(
    id: 'oppo-find-x9-pro',
    brand: 'OPPO',
    name: 'OPPO Find X9 Pro',
    category: Category.phone,
    price: 36900,
    stock: 6,
    chips: ['Dimensity', '16GB', '512GB', '6.8" AMOLED'],
    specs: {
      'Chip': 'MediaTek Dimensity flagship',
      'Memory': '16GB',
      'Display': '6.8" LTPO AMOLED, 120Hz',
      'Camera': 'Hasselblad-tuned triple camera',
      'Battery': 'Large battery, 80W charging',
      'Warranty': '1 year brand warranty',
    },
    variants: [Variant('512GB'), Variant('1TB', 7000)],
    description:
        'Slim flagship with a Hasselblad camera system and a premium glass build.',
    rating: 4.7,
    reviews: 62,
    accent: Color(0xFF2DD4BF),
    accent2: Color(0xFF8B5CF6),
  ),
  Product(
    id: 'vivo-x300-pro',
    brand: 'vivo',
    name: 'vivo X300 Pro',
    category: Category.phone,
    price: 37900,
    stock: 5,
    chips: ['Dimensity', '16GB', '512GB', '6.8" AMOLED'],
    specs: {
      'Chip': 'MediaTek Dimensity flagship',
      'Memory': '16GB',
      'Display': '6.8" LTPO AMOLED, 120Hz',
      'Camera': 'ZEISS-tuned triple camera',
      'Battery': 'Large battery, fast charging',
      'Warranty': '1 year brand warranty',
    },
    variants: [Variant('512GB'), Variant('1TB', 7000)],
    description:
        'Pocket-friendly camera phone with ZEISS optics and a telephoto lens built for portraits.',
    rating: 4.9,
    reviews: 99,
    accent: Color(0xFFEC4899),
    accent2: Color(0xFF6366F1),
  ),
  Product(
    id: 'galaxy-z-fold8',
    brand: 'Samsung',
    name: 'Samsung Galaxy Z Fold8',
    category: Category.phone,
    price: 69900,
    stock: 4,
    featured: true,
    chips: ['Snapdragon Elite', '12GB', '512GB', '8" foldable'],
    specs: {
      'Chip': 'Snapdragon 8 Elite class',
      'Memory': '12GB',
      'Display': 'Main 8" foldable AMOLED + 6.5" cover',
      'Camera': '50MP main + dual zoom',
      'Battery': 'Dual-cell battery, 25W charging',
      'Warranty': '1 year brand warranty',
    },
    variants: [Variant('512GB'), Variant('1TB', 9000)],
    description:
        'A phone that unfolds into a tablet for multitasking, split-screen work and reading.',
    rating: 4.6,
    reviews: 136,
    accent: Color(0xFF818CF8),
    accent2: Color(0xFF22D3EE),
  ),
  Product(
    id: 'galaxy-z-flip7',
    brand: 'Samsung',
    name: 'Samsung Galaxy Z Flip7',
    category: Category.phone,
    price: 34900,
    oldPrice: 39900,
    stock: 8,
    chips: ['Exynos', '12GB', '256GB', '6.9" foldable'],
    specs: {
      'Chip': 'Samsung flagship chipset',
      'Memory': '12GB',
      'Display': '6.9" foldable AMOLED + 4.1" cover screen',
      'Camera': 'Dual 50MP camera',
      'Battery': 'Large battery, 25W charging',
      'Warranty': '1 year brand warranty',
    },
    variants: [Variant('256GB'), Variant('512GB', 5000)],
    description:
        'Compact clamshell that fits in any pocket, with a big cover screen for quick replies.',
    rating: 4.8,
    reviews: 173,
    accent: Color(0xFFF0ABFC),
    accent2: Color(0xFF8B5CF6),
  ),
  Product(
    id: 'iphone-17',
    brand: 'Apple',
    name: 'Apple iPhone 17',
    category: Category.phone,
    price: 29900,
    stock: 15,
    chips: ['A19', '8GB', '256GB', '6.3" OLED'],
    specs: {
      'Chip': 'Apple A19',
      'Memory': '8GB',
      'Display': '6.3" Super Retina XDR, 120Hz',
      'Camera': 'Dual 48MP system',
      'Battery': 'All-day battery, fast charging',
      'Warranty': '1 year brand warranty',
    },
    variants: [Variant('256GB'), Variant('512GB', 9000)],
    description:
        'The everyday iPhone: bright 120Hz display, great dual camera and long battery life.',
    rating: 4.5,
    reviews: 30,
    accent: Color(0xFF38BDF8),
    accent2: Color(0xFFA78BFA),
  ),
  Product(
    id: 'pixel-10a',
    brand: 'Google',
    name: 'Google Pixel 10a',
    category: Category.phone,
    price: 15900,
    stock: 14,
    chips: ['Tensor', '8GB', '128GB', '6.1" OLED'],
    specs: {
      'Chip': 'Google Tensor',
      'Memory': '8GB',
      'Display': '6.1" OLED, 120Hz',
      'Camera': 'Dual rear camera with AI features',
      'Battery': 'All-day battery',
      'Warranty': '1 year brand warranty',
    },
    variants: [Variant('128GB'), Variant('256GB', 3000)],
    description:
        'Affordable Pixel with Google\'s camera software and long update support.',
    rating: 4.7,
    reviews: 67,
    accent: Color(0xFF4ADE80),
    accent2: Color(0xFF60A5FA),
  ),
  Product(
    id: 'galaxy-a56-5g',
    brand: 'Samsung',
    name: 'Samsung Galaxy A56 5G',
    category: Category.phone,
    price: 11900,
    stock: 20,
    chips: ['Exynos', '8GB', '128GB', '6.7" AMOLED'],
    specs: {
      'Chip': 'Samsung Exynos',
      'Memory': '8GB',
      'Display': '6.7" Super AMOLED, 120Hz',
      'Camera': '50MP main + ultra-wide + macro',
      'Battery': '5,000 mAh, 45W charging',
      'Warranty': '1 year brand warranty',
    },
    variants: [Variant('128GB'), Variant('256GB', 2000)],
    description:
        'A great mid-ranger with a bright AMOLED screen, 5G and a multi-year update promise.',
    rating: 4.9,
    reviews: 104,
    accent: Color(0xFF38BDF8),
    accent2: Color(0xFF3B82F6),
  ),
  Product(
    id: 'realme-gt-7',
    brand: 'Realme',
    name: 'Realme GT 7',
    category: Category.phone,
    price: 17900,
    stock: 11,
    chips: ['Snapdragon', '12GB', '256GB', '6.8" AMOLED'],
    specs: {
      'Chip': 'Snapdragon 8 Elite class',
      'Memory': '12GB',
      'Display': '6.8" AMOLED, 120Hz',
      'Camera': '50MP main + ultra-wide',
      'Battery': 'Large battery, fast charging',
      'Warranty': '1 year brand warranty',
    },
    variants: [Variant('256GB'), Variant('512GB', 4000)],
    description:
        'Performance-first phone with flagship silicon at a mid-range price.',
    rating: 4.6,
    reviews: 141,
    accent: Color(0xFFFACC15),
    accent2: Color(0xFFF97316),
  ),
  Product(
    id: 'nothing-phone-4a',
    brand: 'Nothing',
    name: 'Nothing Phone (4a)',
    category: Category.phone,
    price: 12900,
    stock: 13,
    chips: ['Snapdragon', '8GB', '128GB', '6.7" AMOLED'],
    specs: {
      'Chip': 'Snapdragon 7-series',
      'Memory': '8GB',
      'Display': '6.7" AMOLED, 120Hz',
      'Camera': 'Dual 50MP camera',
      'Battery': '5,000 mAh, fast charging',
      'Warranty': '1 year brand warranty',
    },
    variants: [Variant('128GB'), Variant('256GB', 2000)],
    description:
        'Transparent design with Glyph lighting and a clean, fast Nothing OS.',
    rating: 4.8,
    reviews: 178,
    accent: Color(0xFFE5E7EB),
    accent2: Color(0xFFEF4444),
  ),
  // ───────────────────────── Laptops (15) ─────────────────────────
  Product(
    id: 'macbook-air-m5',
    brand: 'Apple',
    name: 'Apple MacBook Air M5',
    category: Category.laptop,
    price: 38900,
    stock: 10,
    featured: true,
    chips: ['M5', '16GB', '512GB SSD', '13.6" Liquid Retina'],
    specs: {
      'Processor': 'Apple M5',
      'Memory': '16GB unified',
      'Storage': '512GB SSD',
      'Display': '13.6" Liquid Retina',
      'Weight': '1.2 kg',
      'Battery': 'Up to 18 hours',
      'Warranty': '1 year brand warranty',
    },
    variants: [Variant('512GB'), Variant('1TB', 12000)],
    description:
        'Thin, silent and fanless with all-day battery. The default choice for students and professionals.',
    rating: 4.5,
    reviews: 35,
    accent: Color(0xFFF0ABFC),
    accent2: Color(0xFF818CF8),
  ),
  Product(
    id: 'macbook-pro-m5-pro',
    brand: 'Apple',
    name: 'Apple MacBook Pro M5 Pro',
    category: Category.laptop,
    price: 79900,
    oldPrice: 84900,
    stock: 6,
    featured: true,
    chips: ['M5 Pro', '24GB', '1TB SSD', '14.2" XDR'],
    specs: {
      'Processor': 'Apple M5 Pro',
      'Memory': '24GB unified',
      'Storage': '1TB SSD',
      'Display': '14.2" Liquid Retina XDR, 120Hz',
      'Weight': '1.6 kg',
      'Battery': 'Up to 20 hours',
      'Warranty': '1 year brand warranty',
    },
    variants: [Variant('1TB'), Variant('2TB', 20000)],
    description:
        'Pro-level performance for video, development and 3D work on a mini-LED display.',
    rating: 4.7,
    reviews: 72,
    accent: Color(0xFFA78BFA),
    accent2: Color(0xFF22D3EE),
  ),
  Product(
    id: 'dell-xps-14',
    brand: 'Dell',
    name: 'Dell XPS 14',
    category: Category.laptop,
    price: 55900,
    stock: 5,
    featured: true,
    chips: ['Core Ultra 7', '32GB', '512GB SSD', '14.5" OLED'],
    specs: {
      'Processor': 'Intel Core Ultra 7',
      'Memory': '32GB LPDDR5x',
      'Storage': '512GB NVMe SSD',
      'Display': '14.5" 3.2K OLED touch',
      'Weight': '1.7 kg',
      'Battery': 'Up to 16 hours',
      'Warranty': '1 year brand warranty',
    },
    variants: [Variant('512GB'), Variant('1TB', 7000), Variant('2TB', 16000)],
    description:
        'Premium aluminium build with a stunning OLED display and a haptic touchpad.',
    rating: 4.9,
    reviews: 109,
    accent: Color(0xFF60A5FA),
    accent2: Color(0xFF3B82F6),
  ),
  Product(
    id: 'rog-zephyrus-g14',
    brand: 'ASUS',
    name: 'ASUS ROG Zephyrus G14',
    category: Category.laptop,
    price: 69900,
    oldPrice: 74900,
    stock: 4,
    featured: true,
    chips: ['Ryzen AI 9', '32GB', '1TB SSD', 'RTX 5070'],
    specs: {
      'Processor': 'AMD Ryzen AI 9',
      'Memory': '32GB LPDDR5x',
      'Storage': '1TB NVMe SSD',
      'Display': '14" 3K OLED, 120Hz',
      'Weight': '1.5 kg',
      'Battery': 'Up to 12 hours',
      'Warranty': '1 year brand warranty',
    },
    variants: [Variant('1TB'), Variant('2TB', 10000)],
    description:
        'Ultra-portable gaming laptop with an OLED screen, dedicated RTX graphics and an all-metal body.',
    rating: 4.6,
    reviews: 146,
    accent: Color(0xFF22D3EE),
    accent2: Color(0xFF8B5CF6),
  ),
  Product(
    id: 'thinkpad-t14',
    brand: 'Lenovo',
    name: 'Lenovo ThinkPad T14',
    category: Category.laptop,
    price: 34900,
    stock: 12,
    chips: ['Core Ultra 5', '16GB', '512GB SSD', '14" WUXGA'],
    specs: {
      'Processor': 'Intel Core Ultra 5 (vPro)',
      'Memory': '16GB DDR5',
      'Storage': '512GB NVMe SSD',
      'Display': '14" WUXGA anti-glare',
      'Weight': '1.4 kg',
      'Battery': 'Up to 14 hours',
      'Warranty': '1 year brand warranty',
    },
    variants: [Variant('16GB / 512GB'), Variant('32GB / 1TB', 12000)],
    description:
        'Legendary keyboard, full set of ports and business-grade security and durability.',
    rating: 4.8,
    reviews: 183,
    accent: Color(0xFF94A3B8),
    accent2: Color(0xFF3B82F6),
  ),
  Product(
    id: 'vivobook-15',
    brand: 'ASUS',
    name: 'ASUS Vivobook 15',
    category: Category.laptop,
    price: 13900,
    stock: 25,
    chips: ['Core i5', '8GB', '512GB SSD', '15.6" FHD'],
    specs: {
      'Processor': 'Intel Core i5',
      'Memory': '8GB DDR4',
      'Storage': '512GB NVMe SSD',
      'Display': '15.6" FHD',
      'Weight': '1.7 kg',
      'Battery': 'Up to 8 hours',
      'Warranty': '1 year brand warranty',
    },
    variants: [Variant('8GB / 512GB'), Variant('16GB / 512GB', 2000)],
    description:
        'Everyday laptop with a roomy screen, numpad keyboard and a price that suits students.',
    rating: 4.5,
    reviews: 40,
    accent: Color(0xFF38BDF8),
    accent2: Color(0xFF6366F1),
  ),
  Product(
    id: 'yoga-slim-7i',
    brand: 'Lenovo',
    name: 'Lenovo Yoga Slim 7i',
    category: Category.laptop,
    price: 32900,
    stock: 9,
    chips: ['Core Ultra 7', '16GB', '512GB SSD', '14" OLED'],
    specs: {
      'Processor': 'Intel Core Ultra 7',
      'Memory': '16GB LPDDR5x',
      'Storage': '512GB NVMe SSD',
      'Display': '14" 2.8K OLED',
      'Weight': '1.3 kg',
      'Battery': 'Up to 15 hours',
      'Warranty': '1 year brand warranty',
    },
    variants: [Variant('512GB'), Variant('1TB', 5000)],
    description:
        'Lightweight aluminium laptop with a vivid OLED display and long battery life.',
    rating: 4.7,
    reviews: 77,
    accent: Color(0xFF2DD4BF),
    accent2: Color(0xFF818CF8),
  ),
  Product(
    id: 'swift-go-14',
    brand: 'Acer',
    name: 'Acer Swift Go 14',
    category: Category.laptop,
    price: 24900,
    stock: 13,
    chips: ['Core Ultra 5', '16GB', '512GB SSD', '14" OLED'],
    specs: {
      'Processor': 'Intel Core Ultra 5',
      'Memory': '16GB LPDDR5x',
      'Storage': '512GB NVMe SSD',
      'Display': '14" 2.8K OLED, 90Hz',
      'Weight': '1.3 kg',
      'Battery': 'Up to 12 hours',
      'Warranty': '1 year brand warranty',
    },
    variants: [Variant('512GB'), Variant('1TB', 4000)],
    description:
        'Portable OLED laptop that balances performance, weight and price.',
    rating: 4.9,
    reviews: 114,
    accent: Color(0xFF4ADE80),
    accent2: Color(0xFF22D3EE),
  ),
  Product(
    id: 'hp-omnibook-5',
    brand: 'HP',
    name: 'HP OmniBook 5',
    category: Category.laptop,
    price: 25900,
    stock: 11,
    chips: ['Snapdragon X', '16GB', '512GB SSD', '14" FHD'],
    specs: {
      'Processor': 'Snapdragon X series',
      'Memory': '16GB LPDDR5x',
      'Storage': '512GB NVMe SSD',
      'Display': '14" 2K IPS',
      'Weight': '1.4 kg',
      'Battery': 'Up to 20 hours',
      'Warranty': '1 year brand warranty',
    },
    variants: [Variant('512GB'), Variant('1TB', 4500)],
    description:
        'Cool, quiet AI laptop with very long battery life for work on the go.',
    rating: 4.6,
    reviews: 151,
    accent: Color(0xFF60A5FA),
    accent2: Color(0xFFA78BFA),
  ),
  Product(
    id: 'vivobook-16-flip',
    brand: 'ASUS',
    name: 'ASUS Vivobook 16 Flip',
    category: Category.laptop,
    price: 21900,
    stock: 8,
    chips: ['Ryzen 7', '16GB', '512GB SSD', '16" touch'],
    specs: {
      'Processor': 'AMD Ryzen 7',
      'Memory': '16GB DDR5',
      'Storage': '512GB NVMe SSD',
      'Display': '16" WUXGA touch, 360° hinge',
      'Weight': '1.9 kg',
      'Battery': 'Up to 10 hours',
      'Warranty': '1 year brand warranty',
    },
    variants: [Variant('512GB'), Variant('1TB', 3500)],
    description:
        'Big-screen convertible that works as a laptop, tent or tablet, with stylus support.',
    rating: 4.8,
    reviews: 188,
    accent: Color(0xFFFBBF24),
    accent2: Color(0xFFF97316),
  ),
  Product(
    id: 'msi-prestige-16-ai',
    brand: 'MSI',
    name: 'MSI Prestige 16 AI+',
    category: Category.laptop,
    price: 49900,
    stock: 5,
    chips: ['Core Ultra 9', '32GB', '1TB SSD', '16" OLED'],
    specs: {
      'Processor': 'Intel Core Ultra 9',
      'Memory': '32GB LPDDR5x',
      'Storage': '1TB NVMe SSD',
      'Display': '16" 3K OLED, 120Hz',
      'Weight': '1.5 kg',
      'Battery': 'Up to 14 hours',
      'Warranty': '1 year brand warranty',
    },
    variants: [Variant('1TB'), Variant('2TB', 9000)],
    description:
        'Creator-class ultraportable with a big OLED screen and on-device AI features.',
    rating: 4.5,
    reviews: 45,
    accent: Color(0xFFEF4444),
    accent2: Color(0xFF8B5CF6),
  ),
  Product(
    id: 'gigabyte-aero-x16',
    brand: 'Gigabyte',
    name: 'Gigabyte AERO X16',
    category: Category.laptop,
    price: 45900,
    stock: 4,
    chips: ['Ryzen AI 7', '32GB', '1TB SSD', 'RTX 5060'],
    specs: {
      'Processor': 'AMD Ryzen AI 7',
      'Memory': '32GB DDR5',
      'Storage': '1TB NVMe SSD',
      'Display': '16" 2.5K IPS, 165Hz',
      'Weight': '2.0 kg',
      'Battery': 'Up to 9 hours',
      'Warranty': '1 year brand warranty',
    },
    variants: [Variant('1TB'), Variant('2TB', 8000)],
    description:
        'Slim creator laptop with dedicated RTX graphics for editing and 3D work.',
    rating: 4.7,
    reviews: 82,
    accent: Color(0xFF22D3EE),
    accent2: Color(0xFF3B82F6),
  ),
  Product(
    id: 'acer-nitro-v-16',
    brand: 'Acer',
    name: 'Acer Nitro V 16',
    category: Category.laptop,
    price: 31900,
    stock: 9,
    chips: ['Core i7', '16GB', '512GB SSD', 'RTX 5050'],
    specs: {
      'Processor': 'Intel Core i7 (H-series)',
      'Memory': '16GB DDR5',
      'Storage': '512GB NVMe SSD',
      'Display': '16" WUXGA, 165Hz',
      'Weight': '2.5 kg',
      'Battery': 'Up to 6 hours',
      'Warranty': '1 year brand warranty',
    },
    variants: [Variant('512GB'), Variant('1TB', 3500)],
    description:
        'Value gaming laptop with a fast 165Hz display and dedicated RTX graphics.',
    rating: 4.9,
    reviews: 119,
    accent: Color(0xFF4ADE80),
    accent2: Color(0xFFEF4444),
  ),
  Product(
    id: 'legion-pro-7i',
    brand: 'Lenovo',
    name: 'Lenovo Legion Pro 7i',
    category: Category.laptop,
    price: 81900,
    oldPrice: 95900,
    stock: 3,
    chips: ['Core Ultra 9', '32GB', '1TB SSD', 'RTX 5080'],
    specs: {
      'Processor': 'Intel Core Ultra 9 HX',
      'Memory': '32GB DDR5',
      'Storage': '1TB NVMe SSD',
      'Display': '16" WQXGA OLED, 240Hz',
      'Weight': '2.7 kg',
      'Battery': 'Up to 7 hours',
      'Warranty': '1 year brand warranty',
    },
    variants: [Variant('1TB'), Variant('2TB', 8000)],
    description:
        'Desktop-class gaming power with top-tier RTX graphics and advanced cooling.',
    rating: 4.6,
    reviews: 156,
    accent: Color(0xFF8B5CF6),
    accent2: Color(0xFFEF4444),
  ),
  Product(
    id: 'macbook-neo',
    brand: 'Apple',
    name: 'Apple MacBook Neo',
    category: Category.laptop,
    price: 22900,
    stock: 14,
    chips: ['A-series', '8GB', '256GB SSD', '13" Liquid Retina'],
    specs: {
      'Processor': 'Apple A-series chip',
      'Memory': '8GB unified',
      'Storage': '256GB SSD',
      'Display': '13" Liquid Retina',
      'Weight': '1.2 kg',
      'Battery': 'Up to 16 hours',
      'Warranty': '1 year brand warranty',
    },
    variants: [Variant('256GB'), Variant('512GB', 5000)],
    description:
        'Apple\'s entry-level MacBook: light, colourful and fast enough for everyday work.',
    rating: 4.8,
    reviews: 193,
    accent: Color(0xFFFBBF24),
    accent2: Color(0xFFF0ABFC),
  ),
];

/// The live product list. Starts with the built-in samples; the cloud sync
/// (cloud.dart) replaces it with Firestore products once there are any.
/// Screens that list products depend on [CatalogScope], so they redraw when
/// it changes.
class Catalog extends ChangeNotifier {
  Catalog(List<Product> initial) {
    _apply(initial);
  }

  List<Product> _products = const [];
  Map<String, Product> _byId = const {};
  Map<String, String> _search = const {};
  List<String> _brands = const [];
  bool _fromCloud = false;

  /// Products shoppers can see, in catalogue order.
  List<Product> get products => _products;
  List<String> get brands => _brands;

  /// True once the list comes from Firestore rather than the samples.
  bool get fromCloud => _fromCloud;

  Product? find(String id) => _byId[id];

  /// Replaces the list (hidden products are left out). An empty cloud list
  /// keeps the samples, so a new Firebase project still shows a shop.
  void replace(List<Product> list, {required bool fromCloud}) {
    final visible = [for (final p in list) if (p.active) p];
    if (fromCloud && visible.isEmpty) {
      if (!_fromCloud) return;
      _fromCloud = false;
      _apply(kSampleProducts);
    } else {
      _fromCloud = fromCloud;
      _apply(visible);
    }
    notifyListeners();
  }

  void _apply(List<Product> list) {
    _products = List.unmodifiable(list);
    _byId = {for (final p in list) p.id: p};
    _search = {
      for (final p in list)
        p.id: '${p.brand} ${p.name} ${p.category.singular} ${p.category.plural} '
                '${p.chips.join(' ')} ${p.secondHand ? '2nd hand used' : 'new'}'
            .toLowerCase(),
    };
    final count = <String, int>{};
    for (final p in list) {
      count[p.brand] = (count[p.brand] ?? 0) + 1;
    }
    _brands = count.keys.toList()
      ..sort((a, b) {
        final c = count[b]!.compareTo(count[a]!);
        return c != 0 ? c : a.compareTo(b);
      });
  }
}

/// The one catalogue the app uses.
final Catalog catalog = Catalog(kSampleProducts);

/// Products shoppers can see right now.
List<Product> get kProducts => catalog.products;

/// Brands ordered by how many products they have, then alphabetically.
List<String> get kBrands => catalog.brands;

/// Product by id, or null when it is no longer in the catalogue
/// (saved carts, wishlists and orders can outlive a product).
Product? findProduct(String id) => catalog.find(id);

/// Product by id for ids that are known to exist.
/// Throws [StateError] for unknown ids; prefer [findProduct] for saved data.
Product productById(String id) =>
    catalog.find(id) ?? (throw StateError('Unknown product id: $id'));

/// True when every word of [query] appears in the product's searchable text,
/// so "macbook 16gb" or "samsung ultra" match regardless of word order.
bool matchesQuery(Product p, List<String> words) {
  if (words.isEmpty) return true;
  final text = catalog._search[p.id] ?? '';
  for (final w in words) {
    if (!text.contains(w)) return false;
  }
  return true;
}

/// Makes widgets that list products redraw when the catalogue changes.
class CatalogScope extends InheritedNotifier<Catalog> {
  const CatalogScope({super.key, required Catalog catalog, required super.child})
      : super(notifier: catalog);

  /// Call in build() of a widget that reads [kProducts] or [kBrands].
  static void watch(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<CatalogScope>();
}

/// Splits raw search input into lower-case words.
List<String> queryWords(String raw) => raw
    .toLowerCase()
    .split(RegExp(r'\s+'))
    .where((w) => w.isNotEmpty)
    .toList(growable: false);

// ───────────────────────── Product photos ─────────────────────────

/// Product id → photo sources (asset paths or http(s) URLs), first = main photo.
///
/// Photos dropped into `assets/images/` named `<product-id>.jpg`,
/// `<product-id>-2.jpg`, `<product-id>-3.png` … are picked up automatically by
/// [loadProductImages]. You can also list URLs here by hand, e.g.
/// `addProductImages('iphone-18-pro-max', ['https://example.com/a.jpg']);`
final Map<String, List<String>> kProductImages = {};

extension ProductPhotos on Product {
  /// Admin-set photos first; otherwise bundled photos named after the id.
  List<String> get images => photos.isNotEmpty ? photos : (kProductImages[id] ?? const []);
}

/// Registers photo sources for a product (deduplicated, order kept).
void addProductImages(String id, Iterable<String> sources) {
  final list = [...?kProductImages[id]];
  for (final s in sources) {
    if (!list.contains(s)) list.add(s);
  }
  kProductImages[id] = List.unmodifiable(list);
}

/// Scans bundled assets for photos that match product ids. Never throws.
Future<void> loadProductImages() async {
  try {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    final ext = RegExp(r'\.(jpe?g|png|webp|gif)$', caseSensitive: false);
    final assets = manifest
        .listAssets()
        .where((a) => a.startsWith('assets/images/') && ext.hasMatch(a))
        .toList();
    for (final p in kSampleProducts) {
      final pattern = RegExp('^${RegExp.escape(p.id)}(?:[-_](\\d+))?\\.[A-Za-z]+\$');
      final found = <(int, String)>[];
      for (final a in assets) {
        final m = pattern.firstMatch(a.split('/').last);
        if (m != null) found.add((int.tryParse(m.group(1) ?? '') ?? 0, a));
      }
      if (found.isEmpty) continue;
      found.sort((a, b) => a.$1.compareTo(b.$1));
      addProductImages(p.id, [for (final f in found) f.$2]);
    }
  } catch (e) {
    debugPrint('Could not scan product photos: $e');
  }
}
