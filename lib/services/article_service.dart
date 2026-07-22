import 'supabase_service.dart';
import '../models/article.dart';

class ArticleService {
  static final _client = SupabaseService.client;

  static const _publishedFilter = 'published';

  /// All published articles, newest first.
  static Future<List<Article>> getArticles() async {
    try {
      final response = await _client
          .from('articles')
          .select('*')
          .eq('status', _publishedFilter)
          .order('created_at', ascending: false);
      return List<Map<String, dynamic>>.from(response)
          .map(Article.fromMap)
          .toList();
    } catch (e) {
      throw Exception('Failed to fetch articles: $e');
    }
  }

  /// Latest published articles for the featured carousel.
  static Future<List<Article>> getFeatured({int limit = 5}) async {
    try {
      final response = await _client
          .from('articles')
          .select('*')
          .eq('status', _publishedFilter)
          .order('created_at', ascending: false)
          .limit(limit);
      return List<Map<String, dynamic>>.from(response)
          .map(Article.fromMap)
          .toList();
    } catch (e) {
      throw Exception('Failed to fetch featured articles: $e');
    }
  }

  static Future<List<Article>> getArticlesByCategory(String category) async {
    try {
      final response = await _client
          .from('articles')
          .select('*')
          .eq('status', _publishedFilter)
          .eq('category', category)
          .order('created_at', ascending: false);
      return List<Map<String, dynamic>>.from(response)
          .map(Article.fromMap)
          .toList();
    } catch (e) {
      throw Exception('Failed to fetch articles: $e');
    }
  }

  static Future<List<Article>> searchArticles(String query) async {
    try {
      final response = await _client
          .from('articles')
          .select('*')
          .eq('status', _publishedFilter)
          .or('title.ilike.%$query%,content.ilike.%$query%')
          .order('created_at', ascending: false);
      return List<Map<String, dynamic>>.from(response)
          .map(Article.fromMap)
          .toList();
    } catch (e) {
      throw Exception('Failed to search articles: $e');
    }
  }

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
      });
    } catch (e) {
      throw Exception('Failed to submit article: $e');
    }
  }
}
