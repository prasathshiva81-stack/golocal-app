import 'package:flutter_dotenv/flutter_dotenv.dart';

class AppConstants {
  // Supabase Configuration
  static String get supabaseUrl => dotenv.env['SUPABASE_URL'] ?? '';
  static String get supabaseAnonKey => dotenv.env['SUPABASE_ANON_KEY'] ?? '';

  // Google Gemini API (for Naradha AI chat) — completely free, 1500 req/day
  // Get your key at: https://aistudio.google.com → Get API Key
  static String get geminiApiKey =>
      dotenv.env['GEMINI_API_KEY'] ?? const String.fromEnvironment('GEMINI_API_KEY', defaultValue: '');

  // App Information
  static String get appName => dotenv.env['APP_NAME'] ?? 'GoLocal';
  static String get appVersion => dotenv.env['APP_VERSION'] ?? '1.0.0';
  static const String appDescription = 'Discover India\'s hidden heartbeat';

  // Map — using OpenStreetMap (free, no key needed)
  static const String osmTileUrl =
      'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

  // Storage Buckets
  static const String avatarsBucket = 'avatars';
  static const String artisanImagesBucket = 'artisan-images';
  static const String productImagesBucket = 'product-images';
  static const String galleryImagesBucket = 'gallery-images';
  static const String folkloreMediaBucket = 'folklore-media';
  static const String chatAttachmentsBucket = 'chat-attachments';

  // Location
  static const double defaultLocationRadius = 50.0; // km
}
