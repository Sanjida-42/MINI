import 'supabase_service.dart';

class ArticleService {
  static final _client = SupabaseService.client;

  // Get all articles (remove status filter)
  static Future<List<Map<String, dynamic>>> getArticles() async {
    try {
      final response = await _client
          .from('articles')
          .select('*')
          .order('created_at', ascending: false);
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      throw Exception('Failed to fetch articles: $e');
    }
  }

  // Get by category (remove status filter)
  static Future<List<Map<String, dynamic>>> getArticlesByCategory(
    String category,
  ) async {
    try {
      final response = await _client
          .from('articles')
          .select('*')
          .eq('category', category)
          .order('created_at', ascending: false);
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      throw Exception('Failed to fetch articles: $e');
    }
  }

  // Search (remove status filter)
  static Future<List<Map<String, dynamic>>> searchArticles(String query) async {
    try {
      final response = await _client
          .from('articles')
          .select('*')
          .or('title.ilike.%$query%,content.ilike.%$query%')
          .order('created_at', ascending: false);
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      throw Exception('Failed to search articles: $e');
    }
  }

  /// Submit a new article for review
  static Future<void> submitArticle({
    required String authorId,
    required String title,
    required String content,
    required String category,
    String? imageUrl,
  }) async {
    try {
      await _client.from('articles').insert({
        'title': title,
        'content': content,
        'category': category,
        'image_url': imageUrl,
        'author_id': authorId,
        // Status is enforced by RLS policy to be 'review'
      });
    } catch (e) {
      throw Exception('Failed to submit article: $e');
    }
  }
}
