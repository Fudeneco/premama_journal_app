import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';
import '../models/echo_photo.dart';
import '../main.dart';
import '../services/premium_service.dart';
import 'premium_screen.dart';

class EchoGalleryScreen extends StatefulWidget {
  const EchoGalleryScreen({super.key});

  @override
  State<EchoGalleryScreen> createState() => _EchoGalleryScreenState();
}

class _EchoGalleryScreenState extends State<EchoGalleryScreen> with SingleTickerProviderStateMixin {
  final appData = AppData();
  final ImagePicker _picker = ImagePicker();
  late AnimationController _penguinAnimationController;

  @override
  void initState() {
    super.initState();
    
    // ペンギンの羽ばたきアニメーションを初期化
    _penguinAnimationController = AnimationController(
      duration: const Duration(milliseconds: 400), // 0.4秒で1サイクル（2枚の画像を切り替え）
      vsync: this,
    );
    
    // アニメーションを繰り返し実行（ウィジェットツリーが構築された後に開始）
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _penguinAnimationController.repeat(reverse: true);
      }
    });
  }

  @override
  void dispose() {
    _penguinAnimationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final photos = appData.echoPhotos;
    // 日付の古い順にソート（昇順）
    photos.sort((a, b) => a.date.compareTo(b.date));
    final premiumService = PremiumService();
    final isPremium = premiumService.isPremium;
    final photoCount = photos.length;
    final maxPhotos = isPremium ? null : 5;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: const Text('エコー写真ギャラリー'),
        actions: [
          if (!isPremium && maxPhotos != null)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(
                child: Text(
                  '$photoCount / $maxPhotos',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: photoCount >= maxPhotos ? Colors.orange : Colors.white,
                  ),
                ),
              ),
            ),
        ],
      ),
      body: Stack(
        children: [
          photos.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.photo_library_outlined,
                        size: 80,
                        color: Colors.grey.shade400,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'エコー写真がありません',
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '右下のボタンから写真を追加してください',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey.shade500,
                        ),
                      ),
                    ],
                  ),
                )
              : GridView.builder(
                  padding: const EdgeInsets.all(8),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                    childAspectRatio: 0.75,
                  ),
                  itemCount: photos.length,
                  itemBuilder: (context, index) {
                    final photo = photos[index];
                    return _buildPhotoCard(photo);
                  },
                ),
          // ペンギンの羽ばたきアニメーション（振り返りページと同じ）
          Positioned(
            bottom: 20,
            left: 20,
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _penguinAnimationController,
                builder: (context, child) {
                  // フレームに応じて画像を切り替え（0=penguin_right2.png, 1=penguin_right3.png）
                  // AnimationControllerの値が0.5未満なら0、0.5以上なら1
                  try {
                    final controllerValue = _penguinAnimationController.value;
                    final frame = controllerValue < 0.5 ? 0 : 1;
                    final imagePath = frame == 0 
                        ? 'assets/images/penguin_right2.png'
                        : 'assets/images/penguin_right3.png';
                    
                    return Image.asset(
                      imagePath,
                      width: 80,
                      height: 80,
                    );
                  } catch (e) {
                    // 初期化エラーが発生した場合は最初の画像を表示
                    return Image.asset(
                      'assets/images/penguin_right2.png',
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
        onPressed: _showAddPhotoDialog,
        backgroundColor: Colors.pink,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  Widget _buildPhotoCard(EchoPhoto photo) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _showPhotoDetail(photo),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 写真
            Expanded(
              child: Image.file(
                File(photo.photoPath),
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    color: Colors.grey.shade300,
                    child: const Icon(Icons.error, color: Colors.grey),
                  );
                },
              ),
            ),
            // 情報
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    DateFormat('yyyy年MM月dd日').format(photo.date),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (photo.pregnancyWeek != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      '妊娠${photo.pregnancyWeek}週目',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.pink.shade700,
                      ),
                    ),
                  ],
                  if (photo.memo != null && photo.memo!.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      photo.memo!,
                      style: TextStyle(
                        fontSize: 10,
                        color: Colors.grey.shade600,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddPhotoDialog() {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('カメラで撮影'),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('ギャラリーから選択'),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? image = await _picker.pickImage(source: source);
      if (image != null && mounted) {
        _showPhotoInfoDialog(image.path);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('写真の選択に失敗しました: $e')),
        );
      }
    }
  }

  // 特定の日付での妊娠週数を計算（出産予定日から）
  int? _calculatePregnancyWeek(DateTime date) {
    final profile = appData.userProfile;
    if (profile?.dueDate == null) return null;
    
    final daysDiff = profile!.dueDate!.difference(date).inDays;
    // 出産予定日は通常40週0日（280日後）
    // 特定の日付での週数 = 40 - (残り日数 / 7)
    final weeksRemaining = daysDiff / 7;
    final week = (40 - weeksRemaining).ceil();
    // 0週未満や40週超は適切な範囲に制限
    if (week < 0) return 0;
    if (week > 40) return 40;
    return week;
  }

  void _showPhotoInfoDialog(String photoPath, {EchoPhoto? photoToEdit}) {
    final isEditMode = photoToEdit != null;
    final dateController = TextEditingController(
      text: DateFormat('yyyy-MM-dd').format(
        isEditMode ? photoToEdit!.date : DateTime.now(),
      ),
    );
    final weekController = TextEditingController(
      text: isEditMode && photoToEdit!.pregnancyWeek != null
          ? photoToEdit!.pregnancyWeek.toString()
          : '',
    );
    final memoController = TextEditingController(
      text: isEditMode ? (photoToEdit!.memo ?? '') : '',
    );
    
    // 日付変更時に妊娠週数を自動計算
    void updatePregnancyWeek() {
      final dateStr = dateController.text.trim();
      try {
        final date = DateFormat('yyyy-MM-dd').parse(dateStr);
        final calculatedWeek = _calculatePregnancyWeek(date);
        if (calculatedWeek != null) {
          weekController.text = calculatedWeek.toString();
        }
      } catch (e) {
        // 日付のパースに失敗した場合は何もしない
      }
    }
    
    // 初期表示時に妊娠週数を自動計算（編集モードで週数が未設定の場合、または新規追加時）
    if (!isEditMode || photoToEdit!.pregnancyWeek == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        updatePregnancyWeek();
      });
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(isEditMode ? 'エコー写真の情報を編集' : 'エコー写真の情報'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: dateController,
                decoration: const InputDecoration(
                  labelText: '日付',
                  hintText: 'yyyy-MM-dd',
                  border: OutlineInputBorder(),
                ),
                readOnly: true,
                onTap: () async {
                  final DateTime? picked = await showDatePicker(
                    context: context,
                    initialDate: isEditMode 
                        ? photoToEdit!.date 
                        : DateTime.now(),
                    firstDate: DateTime(2020),
                    lastDate: DateTime.now(),
                  );
                  if (picked != null) {
                    dateController.text = DateFormat('yyyy-MM-dd').format(picked);
                    // 日付変更時に妊娠週数を自動計算
                    updatePregnancyWeek();
                  }
                },
              ),
              const SizedBox(height: 16),
              TextField(
                controller: weekController,
                decoration: const InputDecoration(
                  labelText: '妊娠週数（オプション）',
                  hintText: '例：12（日付から自動計算されます）',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
                readOnly: true,
                onTap: () {
                  // 読み取り専用だが、タップで日付選択を促す
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('日付を変更すると妊娠週数が自動計算されます'),
                      duration: Duration(seconds: 2),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
              TextField(
                controller: memoController,
                decoration: const InputDecoration(
                  labelText: 'メモ（オプション）',
                  hintText: '例：赤ちゃんの様子、大きさなど',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('キャンセル'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (isEditMode) {
                // 編集モード
                final dateStr = dateController.text.trim();
                DateTime? date;
                try {
                  date = DateFormat('yyyy-MM-dd').parse(dateStr);
                } catch (e) {
                  date = photoToEdit!.date;
                }

                final week = weekController.text.trim().isEmpty
                    ? null
                    : int.tryParse(weekController.text.trim());

                final updatedPhoto = EchoPhoto(
                  id: photoToEdit!.id, // IDは変更しない
                  date: date,
                  photoPath: photoToEdit!.photoPath, // 写真パスは変更しない
                  pregnancyWeek: week,
                  memo: memoController.text.trim().isEmpty
                      ? null
                      : memoController.text.trim(),
                );

                // 更新処理（AppDataにupdateEchoPhotoメソッドがあるか確認が必要）
                // 一旦削除して追加する方法で実装
                await appData.deleteEchoPhoto(photoToEdit!.id);
                await appData.addEchoPhoto(updatedPhoto);
                
                if (context.mounted) {
                  Navigator.pop(context);
                  setState(() {});
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('エコー写真の情報を更新しました')),
                  );
                }
              } else {
                // 新規追加モード
                // エコー写真の制限チェック
                final premiumService = PremiumService();
                final currentPhotoCount = appData.echoPhotos.length;
                
                if (!premiumService.canAddPhoto(currentPhotoCount)) {
                  // 無料版で5枚の制限に達している
                  if (context.mounted) {
                    Navigator.pop(context);
                    _showUpgradeDialog(
                      context,
                      'エコー写真の制限',
                      '無料版では5枚まで保存できます。\nプレミアム版にアップグレードすると、無制限に保存できます。',
                    );
                  }
                  return;
                }

                final dateStr = dateController.text.trim();
                DateTime? date;
                try {
                  date = DateFormat('yyyy-MM-dd').parse(dateStr);
                } catch (e) {
                  date = DateTime.now();
                }

                final week = weekController.text.trim().isEmpty
                    ? null
                    : int.tryParse(weekController.text.trim());

                final photo = EchoPhoto(
                  id: DateTime.now().millisecondsSinceEpoch.toString(),
                  date: date,
                  photoPath: photoPath,
                  pregnancyWeek: week,
                  memo: memoController.text.trim().isEmpty
                      ? null
                      : memoController.text.trim(),
                );

                await appData.addEchoPhoto(photo);
                if (context.mounted) {
                  Navigator.pop(context);
                  setState(() {});
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('エコー写真を追加しました')),
                  );
                }
              }
            },
            child: Text(isEditMode ? '更新' : '保存'),
          ),
        ],
      ),
    );
  }

  // アップグレードダイアログを表示
  void _showUpgradeDialog(BuildContext context, String title, String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('キャンセル'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const PremiumScreen()),
              );
            },
            child: const Text('プレミアム版を見る'),
          ),
        ],
      ),
    );
  }

  void _showPhotoDetail(EchoPhoto photo) {
    final photos = appData.echoPhotos;
    // 日付の古い順にソート（昇順）
    photos.sort((a, b) => a.date.compareTo(b.date));
    final initialIndex = photos.indexWhere((p) => p.id == photo.id);
    
    if (initialIndex == -1) return;
    
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (viewerContext) => _EchoPhotoViewer(
          photos: photos,
          initialIndex: initialIndex,
          onEdit: (photo) async {
            Navigator.pop(viewerContext);
            // ビューアーが閉じられるのを待つ
            await Future.delayed(const Duration(milliseconds: 100));
            if (mounted) {
              _showPhotoInfoDialog(photo.photoPath, photoToEdit: photo);
            }
          },
          onDelete: (photo) async {
            Navigator.pop(viewerContext);
            // ビューアーが閉じられるのを待つ
            await Future.delayed(const Duration(milliseconds: 100));
            if (mounted) {
              _deletePhoto(photo);
            }
          },
        ),
        fullscreenDialog: true,
      ),
    );
  }
  
  void _deletePhoto(EchoPhoto photo) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('削除'),
        content: const Text('このエコー写真を削除しますか？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('キャンセル'),
          ),
          TextButton(
            onPressed: () async {
              await appData.deleteEchoPhoto(photo.id);
              if (context.mounted) {
                Navigator.pop(context);
                setState(() {});
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('エコー写真を削除しました')),
                );
              }
            },
            child: const Text('削除', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}

// エコー写真スライドショービューアー
class _EchoPhotoViewer extends StatefulWidget {
  final List<EchoPhoto> photos;
  final int initialIndex;
  final Future<void> Function(EchoPhoto) onEdit;
  final Future<void> Function(EchoPhoto) onDelete;

  const _EchoPhotoViewer({
    required this.photos,
    required this.initialIndex,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  State<_EchoPhotoViewer> createState() => _EchoPhotoViewerState();
}

class _EchoPhotoViewerState extends State<_EchoPhotoViewer> {
  late PageController _pageController;
  late int _currentIndex;
  final GlobalKey _shareButtonKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _sharePhoto(EchoPhoto photo) async {
    try {
      // sharePositionOriginを取得（iOSで必要）
      Rect? sharePositionOrigin;
      await Future.delayed(Duration.zero, () {
        try {
          final renderBox = _shareButtonKey.currentContext?.findRenderObject() as RenderBox?;
          if (renderBox != null && renderBox.attached && renderBox.hasSize) {
            final position = renderBox.localToGlobal(Offset.zero);
            sharePositionOrigin = Rect.fromLTWH(
              position.dx,
              position.dy,
              renderBox.size.width,
              renderBox.size.height,
            );
          } else {
            // Fallback to center of the screen if renderBox is not available
            final size = MediaQuery.of(context).size;
            sharePositionOrigin = Rect.fromLTWH(
              size.width / 2 - 50,
              50, // AppBarの高さ付近
              100,
              100,
            );
          }
        } catch (e) {
          // Fallback to center of the screen if any error occurs
          final size = MediaQuery.of(context).size;
          sharePositionOrigin = Rect.fromLTWH(
            size.width / 2 - 50,
            50,
            100,
            100,
          );
        }
      });

      await Share.shareXFiles(
        [XFile(photo.photoPath)],
        text: 'エコー写真 - ${DateFormat('yyyy年MM月dd日').format(photo.date)}${photo.pregnancyWeek != null ? '（妊娠${photo.pregnancyWeek}週目）' : ''}',
        sharePositionOrigin: sharePositionOrigin,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('シェアに失敗しました: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentPhoto = widget.photos[_currentIndex];
    
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text(
          '${_currentIndex + 1} / ${widget.photos.length}',
          style: const TextStyle(color: Colors.white),
        ),
        actions: [
          IconButton(
            key: _shareButtonKey,
            icon: const Icon(Icons.share),
            onPressed: () => _sharePhoto(currentPhoto),
            tooltip: 'シェア',
          ),
        ],
      ),
      body: Stack(
        children: [
          PageView.builder(
            controller: _pageController,
            itemCount: widget.photos.length,
            onPageChanged: (index) {
              setState(() {
                _currentIndex = index;
              });
            },
            itemBuilder: (context, index) {
              final photo = widget.photos[index];
              return Center(
                child: InteractiveViewer(
                  minScale: 0.5,
                  maxScale: 3.0,
                  child: Image.file(
                    File(photo.photoPath),
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) {
                      return const Center(
                        child: Icon(
                          Icons.error,
                          color: Colors.white,
                          size: 48,
                        ),
                      );
                    },
                  ),
                ),
              );
            },
          ),
          // 情報とボタン
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Material(
              color: Colors.transparent,
              child: GestureDetector(
                onTap: () {
                  // タップイベントを消費してPageViewに伝播させない
                },
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.7),
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(16),
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        DateFormat('yyyy年MM月dd日').format(currentPhoto.date),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (currentPhoto.pregnancyWeek != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          '妊娠${currentPhoto.pregnancyWeek}週目',
                          style: TextStyle(
                            color: Colors.pink.shade300,
                            fontSize: 14,
                          ),
                        ),
                      ],
                      if (currentPhoto.memo != null && currentPhoto.memo!.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          currentPhoto.memo!,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton.icon(
                            onPressed: () async {
                              await widget.onEdit(currentPhoto);
                            },
                            icon: const Icon(Icons.edit, size: 18),
                            label: const Text('編集'),
                            style: TextButton.styleFrom(
                              foregroundColor: Colors.blue,
                            ),
                          ),
                          const SizedBox(width: 8),
                          TextButton(
                            onPressed: () async {
                              await widget.onDelete(currentPhoto);
                            },
                            child: const Text(
                              '削除',
                              style: TextStyle(color: Colors.red),
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text('閉じる'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

