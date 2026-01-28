import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:convert';

class HelpScreen extends StatefulWidget {
  const HelpScreen({super.key});

  @override
  State<HelpScreen> createState() => _HelpScreenState();
}

class _HelpScreenState extends State<HelpScreen> with SingleTickerProviderStateMixin {
  final ScrollController _scrollController = ScrollController();
  final Map<String, GlobalKey> _sectionKeys = {};
  final GlobalKey _tableOfContentsKey = GlobalKey();
  late AnimationController _penguinAnimationController;
  bool _isAnimationInitialized = false;
  
  // JSONから読み込んだデータ
  Map<String, dynamic>? _helpData;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadHelpContent();
    
    // ペンギンの羽ばたきアニメーションを初期化
    _penguinAnimationController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );
    _isAnimationInitialized = true;
    
    // アニメーションを繰り返し実行（ウィジェットツリーが構築された後に開始）
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _isAnimationInitialized) {
        _penguinAnimationController.repeat(reverse: true);
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    if (_isAnimationInitialized) {
      try {
        if (_penguinAnimationController.isAnimating) {
          _penguinAnimationController.stop();
        }
        _penguinAnimationController.dispose();
      } catch (e) {
        // 既に破棄されている場合は無視
      }
    }
    super.dispose();
  }

  // JSONファイルを読み込む
  Future<void> _loadHelpContent() async {
    try {
      final String jsonString = await rootBundle.loadString('assets/data/help_content.json');
      final Map<String, dynamic> jsonData = jsonDecode(jsonString);
      
      // セクションキーを初期化
      if (jsonData['sections'] != null) {
        for (var section in jsonData['sections']) {
          final title = section['title'] as String;
          _sectionKeys[title] = GlobalKey();
        }
      }
      
      setState(() {
        _helpData = jsonData;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('ヘルプコンテンツの読み込みエラー: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _scrollToSection(String sectionTitle) {
    final key = _sectionKeys[sectionTitle];
    if (key?.currentContext != null) {
      Scrollable.ensureVisible(
        key!.currentContext!,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    }
  }

  void _scrollToTableOfContents() {
    if (_tableOfContentsKey.currentContext != null) {
      Scrollable.ensureVisible(
        _tableOfContentsKey.currentContext!,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    }
  }

  // アイコン名からIconDataを取得
  IconData _getIconData(String iconName) {
    switch (iconName) {
      case 'info_outline': return Icons.info_outline;
      case 'play_circle_outline': return Icons.play_circle_outline;
      case 'touch_app': return Icons.touch_app;
      case 'restaurant': return Icons.restaurant;
      case 'favorite': return Icons.favorite;
      case 'photo_library': return Icons.photo_library;
      case 'local_hospital': return Icons.local_hospital;
      case 'analytics': return Icons.analytics;
      case 'calendar_today': return Icons.calendar_today;
      case 'menu': return Icons.menu;
      case 'favorite_border': return Icons.favorite_border;
      case 'add_circle_outline': return Icons.add_circle_outline;
      case 'event': return Icons.event;
      case 'person': return Icons.person;
      case 'monitor_weight': return Icons.monitor_weight;
      case 'settings': return Icons.settings;
      case 'cloud_upload': return Icons.cloud_upload;
      case 'backup': return Icons.backup;
      case 'restore': return Icons.restore;
      case 'file_download': return Icons.file_download;
      case 'notifications_active': return Icons.notifications_active;
      case 'event_available': return Icons.event_available;
      case 'block': return Icons.block;
      case 'restaurant_menu': return Icons.restaurant_menu;
      case 'notifications': return Icons.notifications;
      case 'error_outline': return Icons.error_outline;
      case 'visibility_off': return Icons.visibility_off;
      case 'cloud_off': return Icons.cloud_off;
      case 'notifications_off': return Icons.notifications_off;
      case 'calendar_view_week': return Icons.calendar_view_week;
      case 'calculate': return Icons.calculate;
      case 'label': return Icons.label;
      case 'timeline': return Icons.timeline;
      case 'tips_and_updates': return Icons.tips_and_updates;
      case 'photo_album': return Icons.photo_album;
      case 'trending_up': return Icons.trending_up;
      case 'share': return Icons.share;
      case 'email': return Icons.email;
      case 'lightbulb_outline': return Icons.lightbulb_outline;
      case 'medical_services': return Icons.medical_services;
      case 'music_note': return Icons.music_note;
      case 'library_music': return Icons.library_music;
      default: return Icons.help_outline;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(
          backgroundColor: Theme.of(context).colorScheme.inversePrimary,
          title: const Text('ヘルプ・使い方'),
        ),
        body: const Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (_helpData == null) {
      return Scaffold(
        appBar: AppBar(
          backgroundColor: Theme.of(context).colorScheme.inversePrimary,
          title: const Text('ヘルプ・使い方'),
        ),
        body: const Center(
          child: Text('ヘルプコンテンツを読み込めませんでした'),
        ),
      );
    }

    final sections = _helpData!['sections'] as List<dynamic>;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: const Text('ヘルプ・使い方'),
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            controller: _scrollController,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 目次
                _buildTableOfContents(context, _tableOfContentsKey, sections),
                
                const SizedBox(height: 24),
                
                // セクションを動的に生成
                ...sections.map((section) {
                  final title = section['title'] as String;
                  final items = section['items'] as List<dynamic>;
                  
                  return Column(
                    children: [
                      _buildSection(
                        title,
                        _sectionKeys[title]!,
                        items.map((item) => _buildItemWidget(item)).toList(),
                      ),
                      const SizedBox(height: 24),
                    ],
                  );
                }),
                
                const SizedBox(height: 32),
              ],
            ),
          ),
          // ペンギンの羽ばたきアニメーション
          if (mounted && _isAnimationInitialized)
            Positioned(
              top: 80,
              right: 20,
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _penguinAnimationController,
                  builder: (context, child) {
                    try {
                      final controllerValue = _penguinAnimationController.value;
                      final frame = controllerValue < 0.5 ? 0 : 1;
                      final imagePath = frame == 0 
                          ? 'assets/images/penguin_right4.png'
                          : 'assets/images/penguin_right5.png';
                      
                      return Image.asset(
                        imagePath,
                        width: 80,
                        height: 80,
                      );
                    } catch (e) {
                      return Image.asset(
                        'assets/images/penguin_right4.png',
                        width: 80,
                        height: 80,
                      );
                    }
                  },
                ),
              ),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _scrollToTableOfContents,
        backgroundColor: const Color(0xFFFC4A7F),
        tooltip: '目次に戻る',
        child: const Icon(Icons.list, color: Colors.white),
      ),
    );
  }

  // アイテムのタイプに応じてウィジェットを生成
  Widget _buildItemWidget(Map<String, dynamic> item) {
    final type = item['type'] as String;
    
    switch (type) {
      case 'expansion':
        return _buildExpansionTile(
          item['title'] as String,
          item['content'] as String,
          _getIconData(item['icon'] as String),
        );
      case 'help':
        return _buildHelpItem(
          item['title'] as String,
          item['description'] as String,
          _getIconData(item['icon'] as String),
        );
      case 'faq':
        return _buildFAQItem(
          item['question'] as String,
          item['answer'] as String,
        );
      case 'contact':
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.blue.shade50,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.blue.shade200),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(_getIconData(item['icon'] as String), color: Colors.blue.shade700, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    item['title'] as String,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.blue.shade700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              _buildRichText(
                item['content'] as String,
                TextStyle(
                  fontSize: 14,
                  color: Colors.grey.shade700,
                ),
              ),
            ],
          ),
        );
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildTableOfContents(BuildContext context, GlobalKey key, List<dynamic> sections) {
    return Container(
      key: key,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.pink.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.pink.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.list, color: Colors.pink.shade700, size: 20),
              const SizedBox(width: 8),
              Text(
                '目次',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.pink.shade700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...sections.map((section) {
            final title = section['title'] as String;
            return _buildTOCItem(title, context);
          }),
        ],
      ),
    );
  }

  Widget _buildTOCItem(String title, BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: () {
          _scrollToSection(title);
        },
        child: Row(
          children: [
            Icon(Icons.chevron_right, size: 16, color: Colors.pink.shade700),
            const SizedBox(width: 4),
            Text(
              title,
              style: TextStyle(
                fontSize: 14,
                color: Colors.pink.shade700,
                decoration: TextDecoration.underline,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(String title, GlobalKey key, List<Widget> children) {
    return Column(
      key: key,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Color(0xFFFC4A7F),
          ),
        ),
        const SizedBox(height: 12),
        ...children,
      ],
    );
  }

  Widget _buildHelpItem(String title, String description, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFFFC4A7F).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: const Color(0xFFFC4A7F), size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade600,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExpansionTile(String title, String content, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        elevation: 1,
        child: ExpansionTile(
          leading: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFFFC4A7F).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: const Color(0xFFFC4A7F), size: 20),
          ),
          title: Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: _buildRichText(
                content,
                TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF5F6F82),
                  height: 1.6,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFAQItem(String question, String answer) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Card(
        elevation: 1,
        child: ExpansionTile(
          leading: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: Colors.orange.shade100,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              'Q',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Colors.orange.shade700,
              ),
            ),
          ),
          title: Text(
            question,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade100,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      'A',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue.shade700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildRichText(
                      answer,
                      TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w500,
                        color: const Color(0xFF5F6F82),
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// **太字**形式と[icon:icon_name]形式をパースしてRichTextで表示する
  Widget _buildRichText(String text, TextStyle baseStyle) {
    final List<InlineSpan> spans = [];
    // アイコンパターン: [icon:icon_name]
    final RegExp iconPattern = RegExp(r'\[icon:([^\]]+)\]');
    // 太字パターン: **text**
    final RegExp boldPattern = RegExp(r'\*\*(.+?)\*\*');
    
    // すべてのマッチ（アイコンと太字）を収集して位置でソート
    final List<_TextMatch> matches = [];
    
    for (final match in iconPattern.allMatches(text)) {
      matches.add(_TextMatch(
        start: match.start,
        end: match.end,
        type: _MatchType.icon,
        content: match.group(1)!,
      ));
    }
    
    for (final match in boldPattern.allMatches(text)) {
      matches.add(_TextMatch(
        start: match.start,
        end: match.end,
        type: _MatchType.bold,
        content: match.group(1)!,
      ));
    }
    
    matches.sort((a, b) => a.start.compareTo(b.start));
    
    int lastIndex = 0;
    
    for (final match in matches) {
      // マッチの前の通常テキスト
      if (match.start > lastIndex) {
        spans.add(TextSpan(
          text: text.substring(lastIndex, match.start),
          style: baseStyle,
        ));
      }
      
      // マッチ部分を処理
      if (match.type == _MatchType.icon) {
        // アイコンをWidgetSpanとして追加
        final iconData = _getIconData(match.content);
        spans.add(WidgetSpan(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Icon(
              iconData,
              size: 18,
              color: const Color(0xFFFC4A7F),
            ),
          ),
        ));
      } else if (match.type == _MatchType.bold) {
        // 太字
        spans.add(TextSpan(
          text: match.content,
          style: baseStyle.copyWith(fontWeight: FontWeight.bold),
        ));
      }
      
      lastIndex = match.end;
    }
    
    // 残りのテキスト
    if (lastIndex < text.length) {
      spans.add(TextSpan(
        text: text.substring(lastIndex),
        style: baseStyle,
      ));
    }
    
    return RichText(
      text: TextSpan(
        style: baseStyle,
        children: spans,
      ),
    );
  }
}

// テキストマッチの種類
enum _MatchType {
  icon,
  bold,
}

// テキストマッチ情報
class _TextMatch {
  final int start;
  final int end;
  final _MatchType type;
  final String content;
  
  _TextMatch({
    required this.start,
    required this.end,
    required this.type,
    required this.content,
  });
}
