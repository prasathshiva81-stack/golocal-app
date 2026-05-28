import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/artisan.dart';
import '../models/food_item.dart';
import '../models/folklore.dart';

class HomeService {
  static HomeService? _instance;
  static HomeService get instance => _instance ??= HomeService._();
  HomeService._();

  final _client = Supabase.instance.client;

  Future<Map<String, dynamic>> getHomeData() async {
    try {
      final results = await Future.wait([
        _fetchArtisans(),
        _fetchFoodItems(),
        _fetchFolklore(),
      ]);
      return {
        'artisans': results[0] as List<Artisan>,
        'food': results[1] as List<FoodItem>,
        'folklore': results[2] as List<Folklore>,
      };
    } catch (e) {
      // Graceful fallback to mock data if Supabase isn't set up yet
      return {
        'artisans': _mockArtisans(),
        'food': _mockFoodItems(),
        'folklore': _mockFolklore(),
      };
    }
  }

  Future<List<Artisan>> _fetchArtisans() async {
    try {
      final response = await _client
          .from('artisans')
          .select()
          .order('rating', ascending: false)
          .limit(10);
      return (response as List).map((j) => Artisan.fromJson(j)).toList();
    } catch (_) {
      return _mockArtisans();
    }
  }

  Future<List<FoodItem>> _fetchFoodItems() async {
    try {
      final response = await _client
          .from('food_items')
          .select()
          .order('rating', ascending: false)
          .limit(10);
      return (response as List).map((j) => FoodItem.fromJson(j)).toList();
    } catch (_) {
      return _mockFoodItems();
    }
  }

  Future<List<Folklore>> _fetchFolklore() async {
    try {
      final response = await _client
          .from('folklore_content')
          .select()
          .order('rating', ascending: false)
          .limit(10);
      return (response as List).map((j) => Folklore.fromJson(j)).toList();
    } catch (_) {
      return _mockFolklore();
    }
  }

  // ── Mock data (used when Supabase tables are empty or unavailable) ──────────

  List<Artisan> _mockArtisans() {
    final now = DateTime.now();
    return [
      Artisan(
        id: 'mock_a1',
        name: 'Rajan Pottery Works',
        description: 'Traditional terracotta pottery passed down 4 generations',
        category: ArtisanCategory.pottery,
        imageUrl:
            'https://images.unsplash.com/photo-1565193566173-7a0ee3dbe261?w=500',
        location: 'Pondicherry',
        rating: 4.8,
        reviewCount: 124,
        isVerified: true,
        skills: ['Terracotta', 'Glazed pottery', 'Decorative tiles'],
        whatsappNumber: '+919876543210',
        latitude: 11.9416,
        longitude: 79.8083,
        createdAt: now,
        updatedAt: now,
      ),
      Artisan(
        id: 'mock_a2',
        name: 'Meera Handlooms',
        description: 'Handwoven silk and cotton textiles using traditional techniques',
        category: ArtisanCategory.weaving,
        imageUrl:
            'https://images.unsplash.com/photo-1558618666-fcd25c85cd64?w=500',
        location: 'Pondicherry',
        rating: 4.6,
        reviewCount: 89,
        isVerified: true,
        skills: ['Silk weaving', 'Cotton textiles', 'Block printing'],
        latitude: 11.9350,
        longitude: 79.8150,
        createdAt: now,
        updatedAt: now,
      ),
      Artisan(
        id: 'mock_a3',
        name: 'Arjun Wood Craft',
        description: 'Intricate wood carvings and furniture inspired by temple art',
        category: ArtisanCategory.woodCarving,
        imageUrl:
            'https://images.unsplash.com/photo-1608501078713-8e445a709b39?w=500',
        location: 'Pondicherry',
        rating: 4.7,
        reviewCount: 67,
        isVerified: false,
        skills: ['Temple carvings', 'Furniture', 'Decorative panels'],
        latitude: 11.9500,
        longitude: 79.8050,
        createdAt: now,
        updatedAt: now,
      ),
      Artisan(
        id: 'mock_a4',
        name: 'Lakshmi Jewellers',
        description: 'Traditional South Indian gold and silver jewellery',
        category: ArtisanCategory.jewelry,
        imageUrl:
            'https://images.unsplash.com/photo-1515562141207-7a88fb7ce338?w=500',
        location: 'Pondicherry',
        rating: 4.9,
        reviewCount: 210,
        isVerified: true,
        skills: ['Gold jewellery', 'Silver work', 'Filigree'],
        latitude: 11.9380,
        longitude: 79.8200,
        createdAt: now,
        updatedAt: now,
      ),
    ];
  }

  List<FoodItem> _mockFoodItems() {
    final now = DateTime.now();
    return [
      FoodItem(
        id: 'mock_f1',
        name: 'Pondicherry Laddu',
        description: 'Sweet gram flour spheres with cardamom and dry fruits',
        imageUrl:
            'https://images.unsplash.com/photo-1606313564200-e75d5e30476c?w=500',
        category: FoodCategory.sweets,
        location: 'MG Road, Pondicherry',
        rating: 4.7,
        reviewCount: 234,
        price: 60.0,
        restaurant: 'Ananda Bhavan Sweets',
        isVegetarian: true,
        isVegan: false,
        ingredients: ['Gram flour', 'Ghee', 'Sugar', 'Cardamom'],
        latitude: 11.9420,
        longitude: 79.8200,
        createdAt: now,
        updatedAt: now,
      ),
      FoodItem(
        id: 'mock_f2',
        name: 'Fish Curry Thali',
        description: 'Traditional Pondicherry fish curry with rice, rasam and sides',
        imageUrl:
            'https://images.unsplash.com/photo-1546833999-b9f581a1996d?w=500',
        category: FoodCategory.traditional,
        location: 'Tamil Quarter, Pondicherry',
        rating: 4.8,
        reviewCount: 456,
        price: 180.0,
        restaurant: 'Sathyam Traditional Foods',
        isVegetarian: false,
        isVegan: false,
        ingredients: ['Fish', 'Tamarind', 'Tomato', 'Spices', 'Coconut'],
        latitude: 11.9440,
        longitude: 79.8120,
        createdAt: now,
        updatedAt: now,
      ),
      FoodItem(
        id: 'mock_f3',
        name: 'Filter Coffee',
        description: 'Strong South Indian filter coffee with frothy milk',
        imageUrl:
            'https://images.unsplash.com/photo-1571934811356-5cc061b6821f?w=500',
        category: FoodCategory.beverages,
        location: 'Old Bus Stand, Pondicherry',
        rating: 4.9,
        reviewCount: 890,
        price: 20.0,
        restaurant: 'Tamil Traditional Tea Stall',
        isVegetarian: true,
        isVegan: false,
        ingredients: ['Coffee decoction', 'Milk', 'Sugar'],
        latitude: 11.9480,
        longitude: 79.8080,
        createdAt: now,
        updatedAt: now,
      ),
      FoodItem(
        id: 'mock_f4',
        name: 'Masala Dosa',
        description: 'Crispy rice crepe with spiced potato filling and chutneys',
        imageUrl:
            'https://images.unsplash.com/photo-1630383249896-424e482df921?w=500',
        category: FoodCategory.streetFood,
        location: 'French Quarter, Pondicherry',
        rating: 4.6,
        reviewCount: 345,
        price: 80.0,
        restaurant: 'Murugan Tiffin Centre',
        isVegetarian: true,
        isVegan: true,
        ingredients: ['Rice batter', 'Potato', 'Onion', 'Spices', 'Oil'],
        latitude: 11.9310,
        longitude: 79.8270,
        createdAt: now,
        updatedAt: now,
      ),
    ];
  }

  List<Folklore> _mockFolklore() {
    final now = DateTime.now();
    return [
      Folklore(
        id: 'mock_fl1',
        title: 'The Legend of Ariyankuppam River',
        description:
            'An ancient tale of a fishermen community that prayed to the sea goddess for protection. The river, they say, was blessed by the goddess herself after a great storm that spared the village.',
        imageUrl:
            'https://images.unsplash.com/photo-1506905925346-21bda4d32df4?w=500',
        type: FolkloreType.legend,
        location: 'Ariyankuppam, Pondicherry',
        rating: 4.5,
        reviewCount: 89,
        origin: '17th century',
        significance: 'Explains the sacred status of the river for local fishermen',
        tags: ['river', 'fishermen', 'goddess', 'sea'],
        latitude: 11.9100,
        longitude: 79.8300,
        createdAt: now,
        updatedAt: now,
      ),
      Folklore(
        id: 'mock_fl2',
        title: 'Karagattam Dance Tradition',
        description:
            'A vibrant folk dance performed during village festivals where dancers balance a pot on their head. Originated as an offering to the rain goddess Mariamman.',
        imageUrl:
            'https://images.unsplash.com/photo-1504609773096-104ff2c73ba4?w=500',
        type: FolkloreType.dance,
        location: 'Villupuram District, Tamil Nadu',
        rating: 4.7,
        reviewCount: 156,
        origin: 'Ancient Tamil tradition',
        significance: 'Cultural offering to rain goddess, performed at harvest time',
        tags: ['dance', 'festival', 'goddess', 'harvest'],
        latitude: 11.9200,
        longitude: 79.4900,
        createdAt: now,
        updatedAt: now,
      ),
      Folklore(
        id: 'mock_fl3',
        title: 'Pongal Harvest Festival',
        description:
            'A four-day festival celebrating the sun, rain, and earth for a bountiful harvest. Each day has a specific significance — Bhogi, Thai Pongal, Mattu Pongal and Kaanum Pongal.',
        imageUrl:
            'https://images.unsplash.com/photo-1609630875171-b1321377ee65?w=500',
        type: FolkloreType.festival,
        location: 'Tamil Nadu, South India',
        rating: 4.9,
        reviewCount: 432,
        origin: 'Sangam era (200 BCE - 200 CE)',
        significance: 'Thanksgiving to sun god and cattle for the harvest',
        tags: ['festival', 'harvest', 'sun', 'cattle', 'thanksgiving'],
        latitude: 11.9416,
        longitude: 79.8083,
        createdAt: now,
        updatedAt: now,
      ),
      Folklore(
        id: 'mock_fl4',
        title: 'Story of the Wandering Saint Ramalinga',
        description:
            'The mystical journey of Saint Ramalinga Vallalar who is said to have attained divine light. He preached universal compassion and left behind the Thiruvarutpa hymns.',
        imageUrl:
            'https://images.unsplash.com/photo-1492691527719-9d1e07e534b4?w=500',
        type: FolkloreType.story,
        location: 'Vadalur, Tamil Nadu',
        rating: 4.8,
        reviewCount: 201,
        origin: '19th century',
        significance: 'Foundation of Samarasa Sutha Sanmarga spiritual philosophy',
        tags: ['saint', 'spiritual', 'hymns', 'compassion'],
        latitude: 11.5550,
        longitude: 79.5620,
        createdAt: now,
        updatedAt: now,
      ),
    ];
  }
}
