import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final String supabaseUrl = Uri.https('ljmoejwbzymyjsfqincl.supabase.co').toString();
const String supabaseAnonKey = 'sb_publishable_OjMKqSmebPmvEvL_Y-wWcw_9xoF8yVT';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: supabaseUrl,
    anonKey: supabaseAnonKey,
  );
  runApp(const FlashgramApp());
}

final supabase = Supabase.instance.client;

class AppSettings extends ChangeNotifier {
  String lang = 'ru';
  String? pinCode;
  String themeMode = 'blue';
  String chatWallpaper = 'default';
  String? customWallpaperPath;

  void setLang(String newLang) {
    lang = newLang;
    notifyListeners();
  }

  void setPin(String? pin) {
    pinCode = pin;
    notifyListeners();
  }

  void setTheme(String mode) {
    themeMode = mode;
    notifyListeners();
  }

  void setWallpaper(String wp) {
    chatWallpaper = wp;
    if (wp != 'custom') customWallpaperPath = null;
    notifyListeners();
  }

  void setCustomWallpaper(String path) {
    customWallpaperPath = path;
    chatWallpaper = 'custom';
    notifyListeners();
  }

  String t(String ru, String en) => lang == 'ru' ? ru : en;

  bool get isLight => themeMode == 'light';

  Color get scaffoldBg {
    switch (themeMode) {
      case 'amoled':
        return const Color(0xFF000000);
      case 'light':
        return const Color(0xFFF0F2F5);
      case 'purple':
        return const Color(0xFF120D1D);
      default:
        return const Color(0xFF0E1621);
    }
  }

  Color get surfaceBg {
    switch (themeMode) {
      case 'amoled':
        return const Color(0xFF121212);
      case 'light':
        return const Color(0xFFFFFFFF);
      case 'purple':
        return const Color(0xFF1E1630);
      default:
        return const Color(0xFF17212B);
    }
  }

  Color get accentColor {
    switch (themeMode) {
      case 'purple':
        return const Color(0xFF9B6BFF);
      default:
        return const Color(0xFF5288C1);
    }
  }

  Color get myBubbleColor {
    switch (themeMode) {
      case 'amoled':
        return const Color(0xFF262626);
      case 'light':
        return const Color(0xFF5288C1);
      case 'purple':
        return const Color(0xFF5B3A9E);
      default:
        return const Color(0xFF2B5278);
    }
  }

  BoxDecoration get chatBackgroundDecoration {
    if (chatWallpaper == 'custom' && customWallpaperPath != null && File(customWallpaperPath!).existsSync()) {
      return BoxDecoration(
        image: DecorationImage(
          image: FileImage(File(customWallpaperPath!)),
          fit: BoxFit.cover,
        ),
      );
    }
    switch (chatWallpaper) {
      case 'space':
        return const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF090D16), Color(0xFF1A237E)],
          ),
        );
      case 'emerald':
        return const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF071A15), Color(0xFF133B30)],
          ),
        );
      case 'sunset':
        return const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF230E24), Color(0xFF4A192C)],
          ),
        );
      default:
        return BoxDecoration(color: scaffoldBg);
    }
  }
}

final appSettings = AppSettings();

class FlashgramApp extends StatefulWidget {
  const FlashgramApp({super.key});

  @override
  State<FlashgramApp> createState() => _FlashgramAppState();
}

class _FlashgramAppState extends State<FlashgramApp> {
  @override
  void initState() {
    super.initState();
    appSettings.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    final base = appSettings.isLight ? ThemeData.light() : ThemeData.dark();
    return MaterialApp(
      title: 'Flashgram',
      debugShowCheckedModeBanner: false,
      theme: base.copyWith(
        scaffoldBackgroundColor: appSettings.scaffoldBg,
        primaryColor: appSettings.accentColor,
        appBarTheme: AppBarTheme(
          backgroundColor: appSettings.surfaceBg,
          foregroundColor: appSettings.isLight ? Colors.black87 : Colors.white,
          elevation: 0,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: appSettings.accentColor,
            foregroundColor: Colors.white,
          ),
        ),
        bottomNavigationBarTheme: BottomNavigationBarThemeData(
          backgroundColor: appSettings.surfaceBg,
          selectedItemColor: appSettings.accentColor,
          unselectedItemColor: const Color(0xFF6C7883),
          type: BottomNavigationBarType.fixed,
        ),
        colorScheme: base.colorScheme.copyWith(
          primary: appSettings.accentColor,
          onPrimary: Colors.white,
          surface: appSettings.surfaceBg,
        ),
      ),
      home: supabase.auth.currentSession == null
          ? const AuthScreen()
          : (appSettings.pinCode != null ? const PinLockScreen() : const HomeScreen()),
    );
  }
}

class PinLockScreen extends StatefulWidget {
  const PinLockScreen({super.key});

  @override
  State<PinLockScreen> createState() => _PinLockScreenState();
}

class _PinLockScreenState extends State<PinLockScreen> {
  final _pinCtrl = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.lock_outline, size: 64, color: appSettings.accentColor),
              const SizedBox(height: 16),
              Text(appSettings.t('Введите код-пароль', 'Enter Passcode'),
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              TextField(
                controller: _pinCtrl,
                obscureText: true,
                keyboardType: TextInputType.number,
                maxLength: 4,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 24, letterSpacing: 12),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: appSettings.surfaceBg,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                ),
                onChanged: (val) {
                  if (val == appSettings.pinCode) {
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute(builder: (_) => const HomeScreen()),
                    );
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLogin = true;
  bool _loading = false;

  Future<void> _submit() async {
    setState(() => _loading = true);
    try {
      final email = _emailController.text.trim();
      final password = _passwordController.text.trim();
      if (_isLogin) {
        await supabase.auth.signInWithPassword(email: email, password: password);
      } else {
        final res = await supabase.auth.signUp(email: email, password: password);
        if (res.user != null) {
          await supabase.from('profiles').upsert({
            'id': res.user!.id,
            'email': email,
            'coins_balance': 100,
          });
        }
      }
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const HomeScreen()),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка: $e'), backgroundColor: Colors.redAccent),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.flash_on_rounded, size: 80, color: appSettings.accentColor),
              const SizedBox(height: 12),
              const Text('Flashgram', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text(
                _isLogin
                    ? appSettings.t('Вход в аккаунт', 'Sign In')
                    : appSettings.t('Регистрация (+100 монет бонусом)', 'Sign Up (+100 bonus coins)'),
                style: const TextStyle(color: Color(0xFF6C7883)),
              ),
              const SizedBox(height: 28),
              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  hintText: 'Email',
                  filled: true,
                  fillColor: appSettings.surfaceBg,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _passwordController,
                obscureText: true,
                decoration: InputDecoration(
                  hintText: appSettings.t('Пароль', 'Password'),
                  filled: true,
                  fillColor: appSettings.surfaceBg,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _loading ? null : _submit,
                  child: _loading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : Text(
                          _isLogin ? appSettings.t('Войти', 'Log In') : appSettings.t('Создать аккаунт', 'Create Account'),
                          style: const TextStyle(fontSize: 16),
                        ),
                ),
              ),
              TextButton(
                onPressed: () => setState(() => _isLogin = !_isLogin),
                child: Text(
                  _isLogin
                      ? appSettings.t('Нет аккаунта? Зарегистрироваться', 'No account? Sign Up')
                      : appSettings.t('Уже есть аккаунт? Войти', 'Have an account? Log In'),
                  style: TextStyle(color: appSettings.accentColor),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    appSettings.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = const [
      ChatsTab(),
      SettingsAndProfileTab(),
    ];

    return Scaffold(
      body: pages[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        items: [
          BottomNavigationBarItem(icon: const Icon(Icons.chat_bubble_rounded), label: appSettings.t('Чаты', 'Chats')),
          BottomNavigationBarItem(icon: const Icon(Icons.settings), label: appSettings.t('Настройки', 'Settings')),
        ],
      ),
    );
  }
}

class ChatsTab extends StatefulWidget {
  const ChatsTab({super.key});

  @override
  State<ChatsTab> createState() => _ChatsTabState();
}

class _ChatsTabState extends State<ChatsTab> {
  List<Map<String, dynamic>> _chats = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadChats();
  }

  Future<void> _loadChats() async {
    final myId = supabase.auth.currentUser?.id;
    if (myId == null) return;
    if (mounted) setState(() => _loading = true);

    try {
      final memberships = await supabase
          .from('chat_members')
          .select('chat_id, is_pinned')
          .eq('user_id', myId);

      List<Map<String, dynamic>> loaded = [];
      for (var m in memberships) {
        final chatId = m['chat_id'];
        final otherMember = await supabase
            .from('chat_members')
            .select('user_id, profiles(id, username, email, full_name)')
            .eq('chat_id', chatId)
            .neq('user_id', myId)
            .maybeSingle();

        final profile = otherMember?['profiles'];
        loaded.add({
          'chat_id': chatId,
          'is_pinned': m['is_pinned'] ?? false,
          'other_user': profile,
        });
      }

      loaded.sort((a, b) => (b['is_pinned'] ? 1 : 0).compareTo(a['is_pinned'] ? 1 : 0));
      if (mounted) {
        setState(() {
          _chats = loaded;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _togglePin(String chatId, bool current) async {
    final myId = supabase.auth.currentUser!.id;
    await supabase
        .from('chat_members')
        .update({'is_pinned': !current})
        .eq('chat_id', chatId)
        .eq('user_id', myId);
    _loadChats();
  }

  void _openNewChatDialog() {
    final searchCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: appSettings.surfaceBg,
        title: Text(appSettings.t('Найти собеседника', 'Find User')),
        content: TextField(
          controller: searchCtrl,
          decoration: InputDecoration(
            hintText: appSettings.t('Введите @username или email', 'Enter @username or email'),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(appSettings.t('Отмена', 'Cancel')),
          ),
          ElevatedButton(
            onPressed: () async {
              final query = searchCtrl.text.trim().replaceAll('@', '').toLowerCase();
              Navigator.pop(ctx);
              if (query.isEmpty) return;

              try {
                final myId = supabase.auth.currentUser!.id;
                final found = await supabase
                    .from('profiles')
                    .select()
                    .or('username.ilike.$query,email.ilike.$query')
                    .neq('id', myId)
                    .maybeSingle();

                if (found == null) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(appSettings.t('Пользователь не найден в базе', 'User not found')),
                        backgroundColor: Colors.orangeAccent,
                      ),
                    );
                  }
                  return;
                }

                final myChats = await supabase
                    .from('chat_members')
                    .select('chat_id')
                    .eq('user_id', myId);
                String? existingChatId;
                for (var c in myChats) {
                  final checkPeer = await supabase
                      .from('chat_members')
                      .select('chat_id')
                      .eq('chat_id', c['chat_id'])
                      .eq('user_id', found['id'])
                      .maybeSingle();
                  if (checkPeer != null) {
                    existingChatId = c['chat_id'];
                    break;
                  }
                }

                String targetChatId;
                if (existingChatId != null) {
                  targetChatId = existingChatId;
                } else {
                  final chat = await supabase.from('chats').insert({'is_group': false}).select().single();
                  targetChatId = chat['id'];
                  await supabase.from('chat_members').insert([
                    {'chat_id': targetChatId, 'user_id': myId},
                    {'chat_id': targetChatId, 'user_id': found['id']},
                  ]);
                }

                await _loadChats();
                if (mounted) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ChatRoomScreen(chatId: targetChatId, peer: found),
                    ),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Ошибка поиска: $e'), backgroundColor: Colors.redAccent),
                  );
                }
              }
            },
            child: Text(appSettings.t('Найти', 'Find')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Flashgram'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadChats),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _chats.isEmpty
              ? Center(
                  child: Text(
                    appSettings.t(
                      'Чатов пока нет.\nНажмите на карандаш снизу, чтобы найти друга!',
                      'No chats yet.\nTap the pencil below to find a friend!',
                    ),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Color(0xFF6C7883), fontSize: 16),
                  ),
                )
              : ListView.separated(
                  itemCount: _chats.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final item = _chats[i];
                    final peer = item['other_user'] ?? {};
                    final name = peer['username'] != null ? '@${peer['username']}' : (peer['email'] ?? 'User');
                    final pinned = item['is_pinned'] == true;

                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: appSettings.accentColor,
                        child: Text(name[0].toUpperCase(), style: const TextStyle(color: Colors.white)),
                      ),
                      title: Row(
                        children: [
                          Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
                          if (pinned) ...[
                            const SizedBox(width: 6),
                            Icon(Icons.push_pin, size: 16, color: appSettings.accentColor),
                          ],
                        ],
                      ),
                      subtitle: Text(peer['email'] ?? '', style: const TextStyle(color: Color(0xFF6C7883))),
                      trailing: IconButton(
                        icon: Icon(pinned ? Icons.push_pin : Icons.push_pin_outlined, color: const Color(0xFF6C7883)),
                        onPressed: () => _togglePin(item['chat_id'], pinned),
                      ),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ChatRoomScreen(chatId: item['chat_id'], peer: peer),
                          ),
                        );
                      },
                    );
                  },
                ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: appSettings.accentColor,
        onPressed: _openNewChatDialog,
        child: const Icon(Icons.edit, color: Colors.white),
      ),
    );
  }
}

class ChatRoomScreen extends StatefulWidget {
  final String chatId;
  final Map<String, dynamic> peer;

  const ChatRoomScreen({super.key, required this.chatId, required this.peer});

  @override
  State<ChatRoomScreen> createState() => _ChatRoomScreenState();
}

class _ChatRoomScreenState extends State<ChatRoomScreen> {
  final _msgCtrl = TextEditingController();
  bool _isBlocked = false;

  @override
  void initState() {
    super.initState();
    _checkBlock();
  }

  Future<void> _checkBlock() async {
    final myId = supabase.auth.currentUser!.id;
    final peerId = widget.peer['id'];
    if (peerId == null) return;
    final res = await supabase
        .from('blocked_users')
        .select()
        .eq('blocker_id', myId)
        .eq('blocked_id', peerId)
        .maybeSingle();
    if (mounted) setState(() => _isBlocked = res != null);
  }

  Future<void> _toggleBlock() async {
    final myId = supabase.auth.currentUser!.id;
    final peerId = widget.peer['id'];
    if (peerId == null) return;
    if (_isBlocked) {
      await supabase.from('blocked_users').delete().eq('blocker_id', myId).eq('blocked_id', peerId);
    } else {
      await supabase.from('blocked_users').insert({'blocker_id': myId, 'blocked_id': peerId});
    }
    _checkBlock();
  }

  Future<void> _sendMessage() async {
    final text = _msgCtrl.text.trim();
    if (text.isEmpty || _isBlocked) return;
    _msgCtrl.clear();

    final myId = supabase.auth.currentUser!.id;
    await supabase.from('messages').insert({
      'chat_id': widget.chatId,
      'sender_id': myId,
      'content': text,
    });
  }

  void _showSoon(String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$feature — добавим в следующем обновлении!')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final myId = supabase.auth.currentUser!.id;
    final peerTitle = widget.peer['username'] != null ? '@${widget.peer['username']}' : (widget.peer['email'] ?? 'Чат');

    return Scaffold(
      appBar: AppBar(
        title: Text(peerTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.card_giftcard, color: Colors.amber),
            onPressed: () {
              showModalBottomSheet(
                context: context,
                backgroundColor: appSettings.surfaceBg,
                builder: (_) => GiftStoreSheet(defaultRecipient: widget.peer['username'] ?? widget.peer['email'] ?? ''),
              );
            },
          ),
          IconButton(icon: const Icon(Icons.call), onPressed: () => _showSoon('Аудиозвонки')),
          IconButton(icon: const Icon(Icons.videocam), onPressed: () => _showSoon('Видеозвонки')),
          PopupMenuButton<String>(
            onSelected: (val) {
              if (val == 'block') _toggleBlock();
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'block',
                child: Text(_isBlocked ? 'Разблокировать' : 'Заблокировать контакт'),
              ),
            ],
          ),
        ],
      ),
      body: Container(
        decoration: appSettings.chatBackgroundDecoration,
        child: Column(
          children: [
            Expanded(
              child: StreamBuilder<List<Map<String, dynamic>>>(
                stream: supabase
                    .from('messages')
                    .stream(primaryKey: ['id'])
                    .eq('chat_id', widget.chatId)
                    .order('created_at', ascending: true),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final msgs = snapshot.data!;
                  return ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: msgs.length,
                    itemBuilder: (context, i) {
                      final m = msgs[i];
                      final isMe = m['sender_id'] == myId;
                      return Align(
                        alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
                          decoration: BoxDecoration(
                            color: isMe ? appSettings.myBubbleColor : appSettings.surfaceBg.withOpacity(0.92),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text(
                            m['content'] ?? '',
                            style: TextStyle(
                              fontSize: 16,
                              color: isMe ? Colors.white : (appSettings.isLight ? Colors.black87 : Colors.white),
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
            if (_isBlocked)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                color: Colors.redAccent.withOpacity(0.2),
                child: const Text('Вы заблокировали этот контакт', textAlign: TextAlign.center),
              )
            else
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                color: appSettings.surfaceBg,
                child: SafeArea(
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.attach_file, color: Color(0xFF6C7883)),
                        onPressed: () => _showSoon('Отправка фото и файлов'),
                      ),
                      Expanded(
                        child: TextField(
                          controller: _msgCtrl,
                          decoration: InputDecoration(
                            hintText: appSettings.t('Сообщение...', 'Message...'),
                            border: InputBorder.none,
                          ),
                          onSubmitted: (_) => _sendMessage(),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.mic, color: Color(0xFF6C7883)),
                        onPressed: () => _showSoon('Голосовые и видеокружки'),
                      ),
                      IconButton(
                        icon: Icon(Icons.send, color: appSettings.accentColor),
                        onPressed: _sendMessage,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class GiftStoreSheet extends StatelessWidget {
  final String defaultRecipient;
  final VoidCallback? onGiftSent;

  const GiftStoreSheet({super.key, this.defaultRecipient = '', this.onGiftSent});

  static const List<Map<String, dynamic>> catalog = [
    {'id': '11111111-1111-1111-1111-111111111111', 'name': 'Плюшевый мишка', 'icon': '🧸', 'price': 15},
    {'id': '22222222-2222-2222-2222-222222222222', 'name': 'Красное сердце', 'icon': '❤️', 'price': 15},
    {'id': '33333333-3333-3333-3333-333333333333', 'name': 'Букет цветов', 'icon': '💐', 'price': 25},
    {'id': '44444444-4444-4444-4444-444444444444', 'name': 'Праздничный торт', 'icon': '🎂', 'price': 50},
    {'id': '55555555-5555-5555-5555-555555555555', 'name': 'Ракета Flashgram', 'icon': '🚀', 'price': 50},
    {'id': '66666666-6666-6666-6666-666666666666', 'name': 'Золотая корона', 'icon': '👑', 'price': 100},
  ];

  void _confirmGift(BuildContext context, Map<String, dynamic> gift) {
    final toCtrl = TextEditingController(text: defaultRecipient);
    final noteCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: appSettings.surfaceBg,
        title: Text('${gift['icon']} ${gift['name']} (${gift['price']} монет)'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: toCtrl,
              decoration: const InputDecoration(
                labelText: 'Кому (@username или email)',
                hintText: 'Пусто = купить себе в профиль',
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: noteCtrl,
              decoration: const InputDecoration(labelText: 'Подпись к подарку'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Отмена')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                final myId = supabase.auth.currentUser!.id;
                final me = await supabase.from('profiles').select().eq('id', myId).single();
                final balance = (me['coins_balance'] ?? 0) as int;
                final price = gift['price'] as int;

                if (balance < price) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Недостаточно монет!'), backgroundColor: Colors.redAccent),
                    );
                  }
                  return;
                }

                String recipientId = myId;
                final target = toCtrl.text.trim().replaceAll('@', '').toLowerCase();
                if (target.isNotEmpty) {
                  final peer = await supabase
                      .from('profiles')
                      .select()
                      .or('username.ilike.$target,email.ilike.$target')
                      .maybeSingle();
                  if (peer == null) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Получатель не найден')),
                      );
                    }
                    return;
                  }
                  recipientId = peer['id'];
                }

                await supabase
                    .from('profiles')
                    .update({'coins_balance': balance - price})
                    .eq('id', myId);

                await supabase.from('user_gifts').insert({
                  'user_id': recipientId,
                  'sender_id': myId,
                  'gift_id': gift['id'],
                  'message_text': noteCtrl.text.trim().isEmpty ? null : noteCtrl.text.trim(),
                });

                onGiftSent?.call();
                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('${gift['icon']} Подарок отправлен!')),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Ошибка: $e'), backgroundColor: Colors.redAccent),
                  );
                }
              }
            },
            child: const Text('Отправить'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Магазин подарков Flashgram', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            itemCount: catalog.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              childAspectRatio: 0.9,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
            ),
            itemBuilder: (_, i) {
              final g = catalog[i];
              return InkWell(
                onTap: () => _confirmGift(context, g),
                child: Container(
                  decoration: BoxDecoration(
                    color: appSettings.scaffoldBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(g['icon'], style: const TextStyle(fontSize: 32)),
                      const SizedBox(height: 4),
                      Text(g['name'], textAlign: TextAlign.center, style: const TextStyle(fontSize: 12)),
                      Text('${g['price']} 🪙', style: const TextStyle(color: Colors.amber, fontSize: 12)),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class SettingsAndProfileTab extends StatefulWidget {
  const SettingsAndProfileTab({super.key});

  @override
  State<SettingsAndProfileTab> createState() => _SettingsAndProfileTabState();
}

class _SettingsAndProfileTabState extends State<SettingsAndProfileTab> {
  Map<String, dynamic>? _profile;
  List<Map<String, dynamic>> _myGifts = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final user = supabase.auth.currentUser;
    if (user == null) return;
    try {
      var prof = await supabase.from('profiles').select().eq('id', user.id).maybeSingle();
      if (prof == null) {
        prof = await supabase.from('profiles').upsert({
          'id': user.id,
          'email': user.email,
          'coins_balance': 100,
        }).select().single();
      }
      final gifts = await supabase
          .from('user_gifts')
          .select('*, gifts_catalog(*)')
          .eq('user_id', user.id);
      if (mounted) {
        setState(() {
          _profile = prof;
          _myGifts = List<Map<String, dynamic>>.from(gifts);
        });
      }
    } catch (_) {}
  }

  void _editUsername() {
    final ctrl = TextEditingController(text: _profile?['username'] ?? '');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: appSettings.surfaceBg,
        title: Text(appSettings.t('Ваш @username', 'Your @username')),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(
            prefixText: '@',
            hintText: 'username',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(appSettings.t('Отмена', 'Cancel'))),
          ElevatedButton(
            onPressed: () async {
              final raw = ctrl.text.trim().replaceAll('@', '').toLowerCase();
              Navigator.pop(ctx);
              if (raw.isEmpty) return;

              if (!RegExp(r'^[a-z0-9_]{3,20}$').hasMatch(raw)) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Только латиница, цифры и _, от 3 до 20 символов'),
                      backgroundColor: Colors.orangeAccent,
                    ),
                  );
                }
                return;
              }

              try {
                final user = supabase.auth.currentUser!;
                final taken = await supabase
                    .from('profiles')
                    .select('id')
                    .eq('username', raw)
                    .neq('id', user.id)
                    .maybeSingle();

                if (taken != null) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Этот @username уже занят'),
                        backgroundColor: Colors.redAccent,
                      ),
                    );
                  }
                  return;
                }

                await supabase.from('profiles').upsert({
                  'id': user.id,
                  'email': user.email,
                  'username': raw,
                });

                await _loadData();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Юзернейм @$raw сохранён!')),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Ошибка сохранения: $e'), backgroundColor: Colors.redAccent),
                  );
                }
              }
            },
            child: Text(appSettings.t('Сохранить', 'Save')),
          ),
        ],
      ),
    );
  }

  void _chooseThemeDialog() {
    showDialog(
      context: context,
      builder: (ctx) => SimpleDialog(
        backgroundColor: appSettings.surfaceBg,
        title: Text(appSettings.t('Тема интерфейса', 'App Theme')),
        children: [
          SimpleDialogOption(
            onPressed: () {
              appSettings.setTheme('blue');
              Navigator.pop(ctx);
            },
            child: const Text('🌊 Классическая синяя'),
          ),
          SimpleDialogOption(
            onPressed: () {
              appSettings.setTheme('amoled');
              Navigator.pop(ctx);
            },
            child: const Text('🌑 Чёрная (AMOLED)'),
          ),
          SimpleDialogOption(
            onPressed: () {
              appSettings.setTheme('light');
              Navigator.pop(ctx);
            },
            child: const Text('☀️ Светлая'),
          ),
          SimpleDialogOption(
            onPressed: () {
              appSettings.setTheme('purple');
              Navigator.pop(ctx);
            },
            child: const Text('🔮 Фиолетовая'),
          ),
        ],
      ),
    );
  }

  Future<void> _pickGalleryWallpaper() async {
    final picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      appSettings.setCustomWallpaper(image.path);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(appSettings.t('Своё фото установлено на обои!', 'Custom photo set as wallpaper!'))),
        );
      }
    }
  }

  void _chooseWallpaperDialog() {
    showDialog(
      context: context,
      builder: (ctx) => SimpleDialog(
        backgroundColor: appSettings.surfaceBg,
        title: Text(appSettings.t('Обои в чатах', 'Chat Wallpaper')),
        children: [
          SimpleDialogOption(
            onPressed: () {
              Navigator.pop(ctx);
              _pickGalleryWallpaper();
            },
            child: Text(
              appSettings.t('🖼 Выбрать своё фото из галереи', '🖼 Pick photo from gallery'),
              style: TextStyle(fontWeight: FontWeight.bold, color: appSettings.accentColor),
            ),
          ),
          const Divider(),
          SimpleDialogOption(
            onPressed: () {
              appSettings.setWallpaper('default');
              Navigator.pop(ctx);
            },
            child: const Text('🎨 Стандартный фон'),
          ),
          SimpleDialogOption(
            onPressed: () {
              appSettings.setWallpaper('space');
              Navigator.pop(ctx);
            },
            child: const Text('🌌 Космос (Индиго)'),
          ),
          SimpleDialogOption(
            onPressed: () {
              appSettings.setWallpaper('emerald');
              Navigator.pop(ctx);
            },
            child: const Text('🌲 Изумруд (Зелёный)'),
          ),
          SimpleDialogOption(
            onPressed: () {
              appSettings.setWallpaper('sunset');
              Navigator.pop(ctx);
            },
            child: const Text('🌅 Закат (Бордовый)'),
          ),
        ],
      ),
    );
  }

  void _setPinDialog() {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: appSettings.surfaceBg,
        title: Text(appSettings.t('Код-пароль (4 цифры)', 'Passcode (4 digits)')),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          maxLength: 4,
          decoration: InputDecoration(hintText: appSettings.t('Пусто = отключить', 'Empty = disable')),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(appSettings.t('Отмена', 'Cancel'))),
          ElevatedButton(
            onPressed: () {
              final pin = ctrl.text.trim();
              appSettings.setPin(pin.length == 4 ? pin : null);
              Navigator.pop(ctx);
              setState(() {});
            },
            child: const Text('ОК'),
          ),
        ],
      ),
    );
  }

  Future<void> _openBlockedList() async {
    final myId = supabase.auth.currentUser!.id;
    final list = await supabase
        .from('blocked_users')
        .select('blocked_id, profiles!blocked_users_blocked_id_fkey(email, username)')
        .eq('blocker_id', myId);
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: appSettings.surfaceBg,
        title: Text(appSettings.t('Чёрный список', 'Blocked Users')),
        content: SizedBox(
          width: double.maxFinite,
          child: list.isEmpty
              ? Text(appSettings.t('Список пуст', 'List is empty'))
              : ListView.builder(
                  shrinkWrap: true,
                  itemCount: list.length,
                  itemBuilder: (_, i) {
                    final p = list[i]['profiles'];
                    return ListTile(
                      title: Text(p?['username'] ?? p?['email'] ?? 'User'),
                      trailing: TextButton(
                        onPressed: () async {
                          await supabase
                              .from('blocked_users')
                              .delete()
                              .eq('blocker_id', myId)
                              .eq('blocked_id', list[i]['blocked_id']);
                          if (ctx.mounted) Navigator.pop(ctx);
                        },
                        child: Text(appSettings.t('Разблокировать', 'Unblock')),
                      ),
                    );
                  },
                ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final coins = _profile?['coins_balance'] ?? 100;
    final username = _profile?['username'];
    final email = supabase.auth.currentUser?.email ?? '';

    return Scaffold(
      appBar: AppBar(
        title: Text(appSettings.t('Профиль и настройки', 'Profile & Settings')),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadData),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await supabase.auth.signOut();
              if (mounted) {
                Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const AuthScreen()));
              }
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: appSettings.surfaceBg, borderRadius: BorderRadius.circular(16)),
            child: Column(
              children: [
                CircleAvatar(radius: 36, backgroundColor: appSettings.accentColor, child: const Icon(Icons.person, size: 36, color: Colors.white)),
                const SizedBox(height: 10),
                Text(username != null ? '@$username' : appSettings.t('Ник не задан', 'No username'),
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                Text(email, style: const TextStyle(color: Color(0xFF6C7883))),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.monetization_on, color: Colors.amber),
                    const SizedBox(width: 6),
                    Text('$coins ${appSettings.t('монет', 'coins')}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  ],
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  icon: const Icon(Icons.card_giftcard),
                  label: Text(appSettings.t('Подарить / Купить подарок', 'Send / Buy Gift')),
                  onPressed: () {
                    showModalBottomSheet(
                      context: context,
                      backgroundColor: appSettings.surfaceBg,
                      builder: (_) => GiftStoreSheet(onGiftSent: _loadData),
                    );
                  },
                ),
                if (_myGifts.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Text(appSettings.t('Подарки в профиле:', 'Profile gifts:'), style: const TextStyle(color: Color(0xFF6C7883), fontSize: 13)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _myGifts.map((ug) {
                      final icon = ug['gifts_catalog']?['image_url'] ?? '🎁';
                      final note = ug['message_text'];
                      return GestureDetector(
                        onTap: () {
                          if (note != null) {
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Подпись: $note')));
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: appSettings.scaffoldBg,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(icon, style: const TextStyle(fontSize: 26)),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          Container(
            decoration: BoxDecoration(color: appSettings.surfaceBg, borderRadius: BorderRadius.circular(16)),
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.alternate_email, color: appSettings.accentColor),
                  title: Text(appSettings.t('Изменить @username', 'Change @username')),
                  subtitle: Text(username != null ? '@$username' : appSettings.t('Нажмите, чтобы выбрать', 'Tap to choose')),
                  onTap: _editUsername,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.palette, color: Colors.orangeAccent),
                  title: Text(appSettings.t('Тема интерфейса', 'App Theme')),
                  subtitle: Text(appSettings.themeMode.toUpperCase()),
                  onTap: _chooseThemeDialog,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.wallpaper, color: Colors.cyanAccent),
                  title: Text(appSettings.t('Обои в чатах', 'Chat Wallpaper')),
                  subtitle: Text(appSettings.chatWallpaper == 'custom'
                      ? appSettings.t('Своё фото из галереи', 'Custom photo')
                      : appSettings.chatWallpaper),
                  onTap: _chooseWallpaperDialog,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.lock, color: Colors.greenAccent),
                  title: Text(appSettings.t('Конфиденциальность и код-пароль', 'Privacy & Passcode')),
                  subtitle: Text(appSettings.pinCode != null
                      ? appSettings.t('Код-пароль включён', 'Passcode enabled')
                      : appSettings.t('Установить PIN-код на вход', 'Set PIN passcode')),
                  onTap: _setPinDialog,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.block, color: Colors.redAccent),
                  title: Text(appSettings.t('Заблокированные контакты', 'Blocked Contacts')),
                  subtitle: Text(appSettings.t('Управление чёрным списком', 'Manage blacklist')),
                  onTap: _openBlockedList,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.language, color: Colors.purpleAccent),
                  title: Text(appSettings.t('Язык / Language', 'Language / Язык')),
                  subtitle: Text(appSettings.lang == 'ru' ? 'Русский' : 'English'),
                  onTap: () {
                    appSettings.setLang(appSettings.lang == 'ru' ? 'en' : 'ru');
                    setState(() {});
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
