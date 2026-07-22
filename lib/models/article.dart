class Article {
  final String id;
  final String title;
  final String content;
  final String category;
  final String? imageUrl;
  final String? authorId;
  final String status;
  final DateTime? createdAt;

  Article({
    required this.id,
    required this.title,
    required this.content,
    required this.category,
    this.imageUrl,
    this.authorId,
    this.status = 'published',
    this.createdAt,
  });

  factory Article.fromMap(Map<String, dynamic> map) {
    return Article(
      id: map['id']?.toString() ?? '',
      title: map['title'] as String? ?? 'Untitled',
      content: map['content'] as String? ?? '',
      category: map['category'] as String? ?? 'General',
      imageUrl: map['image_url'] as String?,
      authorId: map['author_id'] as String?,
      status: map['status'] as String? ?? 'published',
      createdAt: map['created_at'] != null
          ? DateTime.tryParse(map['created_at'].toString())
          : null,
    );
  }
}
