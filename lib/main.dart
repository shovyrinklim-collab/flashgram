import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const String projectId = 'ljmoejwbzymyjsfqincl';
const String supabaseUrl = 'https://$projectId.supabase.co';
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

  void setLang(String newLang) {
    lang = newLang;
    notifyListeners();
  }

  void setPin(String? pin) {
    pinCode = pin;
    notifyListeners();
  }

  String t(String ru, String en) => lang == 'ru' ? ru : en;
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
    appSettings.addListener(() => setState(() {}));
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flashgram',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0E1621),
        primaryColor: const Color(0xFF2B5278),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF17212B),
          elevation: 0,
        ),
        bottomNavigationBarTheme: const BottomNavigationBarThemeData(
          backgroundColor: Color(0xFF17212B),
          selectedItemColor: Color(0xFF5288C1),
          unselectedItemColor: Color(0xFF6C7883),
          type: BottomNavigationBarType.fixed,
        ),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF5288C1),
          secondary: Color(0xFF2B5278),
          surface: Color(0xFF17212B),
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
              const Icon(Icons.lock_outline, size: 64, color: Color(0xFF5288C1)),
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
                  fillColor: const Color(0xFF17212B),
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
  final _usernameController = TextEditingController();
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
        final uname = _usernameController.text.trim().replaceAll('@', '').toLowerCase();
        if (res.user != null && uname.isNotEmpty) {
          await supabase.from('profiles').update({'username': uname}).eq('id', res.user!.id);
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
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(height: 40),
              const Icon(Icons.flash_on_rounded, size: 80, color: Color(0xFF5288C1)),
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
              if (!_isLogin) ...[
                TextField(
                  controller: _usernameController,
                  decoration: InputDecoration(
                    hintText: '@username (например, alex)',
                    filled: true,
                    fillColor: const Color(0xFF17212B),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 14),
              ],
              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  hintText: 'Email',
                  filled: true,
                  fillColor: const Color(0xFF17212B),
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
                  fillColor: const Color(0xFF17212B),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _loading ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF5288C1),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: _loading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : Text(
                          _isLogin ? appSettings.t('Войти', 'Log In') : appSettings.t('Создать аккаунт', 'Create Account'),
                          style: const TextStyle(fontSize: 16, color: Colors.white),
                        ),
                ),
              ),
              TextButton(
                onPressed: () => setState(() => _isLogin = !_isLogin),
                child: Text(
                  _isLogin
                      ? appSettings.t('Нет аккаунта? Зарегистрироваться', 'No account? Sign Up')
                      : appSettings.t('Уже есть аккаунт? Войти', 'Have an account? Log In'),
                  style: const TextStyle(color: Color(0xFF5288C1)),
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

  final List<Widget> _pages = const [
    ChatsTab(),
    GiftsTab(),
    SettingsAndProfileTab(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _pages[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        items: [
          BottomNavigationBarItem(icon: const Icon(Icons.chat_bubble_rounded), label: appSettings.t('Чаты', 'Chats')),
          BottomNavigationBarItem(icon: const Icon(Icons.card_giftcard), label: appSettings.t('Подарки', 'Gifts')),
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
    setState(() => _loading = true);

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
        backgroundColor: const Color(0xFF17212B),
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
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF5288C1)),
            onPressed: () async {
              final query = searchCtrl.text.trim().replaceAll('@', '').toLowerCase();
              Navigator.pop(ctx);
              if (query.isEmpty) return;

              final myId = supabase.auth.currentUser!.id;
              final found = await supabase
                  .from('profiles')
                  .select()
                  .or('username.eq.$query,email.eq.$query')
                  .neq('id', myId)
                  .maybeSingle();

              if (found == null) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(appSettings.t('Пользователь не найден', 'User not found'))),
                  );
                }
                return;
              }

              final chat = await supabase.from('chats').insert({'is_group': false}).select().single();
              await supabase.from('chat_members').insert([
                {'chat_id': chat['id'], 'user_id': myId},
                {'chat_id': chat['id'], 'user_id': found['id']},
              ]);

              await _loadChats();
              if (mounted) {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ChatRoomScreen(chatId: chat['id'], peer: found),
                  ),
                );
              }
            },
            child: Text(appSettings.t('Написать', 'Chat')),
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
                  separatorBuilder: (_, __) => const Divider(height: 1, color: Color(0xFF17212B)),
                  itemBuilder: (context, i) {
                    final item = _chats[i];
                    final peer = item['other_user'] ?? {};
                    final name = peer['username'] != null ? '@${peer['username']}' : (peer['email'] ?? 'User');
                    final pinned = item['is_pinned'] == true;

                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: const Color(0xFF5288C1),
                        child: Text(name[0].toUpperCase(), style: const TextStyle(color: Colors.white)),
                      ),
                      title: Row(
                        children: [
                          Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
                          if (pinned) ...[
                            const SizedBox(width: 6),
                            const Icon(Icons.push_pin, size: 16, color: Color(0xFF5288C1)),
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
        backgroundColor: const Color(0xFF5288C1),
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
      body: Column(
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
                          color: isMe ? const Color(0xFF2B5278) : const Color(0xFF182533),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(m['content'] ?? '', style: const TextStyle(fontSize: 16)),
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
              color: const Color(0xFF17212B),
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
                      icon: const Icon(Icons.send, color: Color(0xFF5288C1)),
                      onPressed: _sendMessage,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class GiftsTab extends StatefulWidget {
  const GiftsTab({super.key});

  @override
  State<GiftsTab> createState() => _GiftsTabState();
}

class _GiftsTabState extends State<GiftsTab> {
  List<Map<String, dynamic>> _gifts = [];
  int _myCoins = 100;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final myId = supabase.auth.currentUser?.id;
    final data = await supabase.from('gifts_catalog').select().order('price_coins', ascending: true);
    if (myId != null) {
      final me = await supabase.from('profiles').select('coins_balance').eq('id', myId).maybeSingle();
      if (me != null) _myCoins = me['coins_balance'] as int;
    }
    if (mounted) setState(() => _gifts = List<Map<String, dynamic>>.from(data));
  }

  void _openSendGiftDialog(Map<String, dynamic> gift) {
    final recipientCtrl = TextEditingController();
    final noteCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF17212B),
        title: Row(
          children: [
            Text(gift['image_url'] ?? '🎁', style: const TextStyle(fontSize: 28)),
            const SizedBox(width: 8),
            Expanded(child: Text(gift['name'] ?? '')),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: recipientCtrl,
              decoration: const InputDecoration(
                labelText: 'Кому (@username или email)',
                hintText: 'Оставьте пустым, чтобы купить себе',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: noteCtrl,
              decoration: const InputDecoration(
                labelText: 'Подпись к подарку (необязательно)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Отмена')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF5288C1)),
            onPressed: () async {
              Navigator.pop(ctx);
              await _processGiftPurchase(
                gift,
                recipientCtrl.text.trim().replaceAll('@', '').toLowerCase(),
                noteCtrl.text.trim(),
              );
            },
            child: Text('Отправить за ${gift['price_coins']} монет'),
          ),
        ],
      ),
    );
  }

  Future<void> _processGiftPurchase(Map<String, dynamic> gift, String targetQuery, String note) async {
    final myId = supabase.auth.currentUser!.id;
    final me = await supabase.from('profiles').select().eq('id', myId).single();
    final coins = me['coins_balance'] as int;
    final price = gift['price_coins'] as int;

    if (coins < price) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Недостаточно монет!')));
      }
      return;
    }

    String targetId = myId;
    String targetName = 'себе в профиль';

    if (targetQuery.isNotEmpty) {
      final found = await supabase
          .from('profiles')
          .select()
          .or('username.eq.$targetQuery,email.eq.$targetQuery')
          .maybeSingle();

      if (found == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Получатель не найден!')));
        }
        return;
      }
      targetId = found['id'];
      targetName = found['username'] != null ? '@${found['username']}' : found['email'];
    }

    await supabase.from('profiles').update({'coins_balance': coins - price}).eq('id', myId);
    await supabase.from('user_gifts').insert({
      'gift_id': gift['id'],
      'owner_id': targetId,
      'sender_id': myId,
      'message_text': note.isEmpty ? null : note,
    });

    _loadData();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Подарок ${gift['image_url']} отправлен ($targetName)!')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Магазин подарков'),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Center(
              child: Row(
                children: [
                  const Icon(Icons.monetization_on, color: Colors.amber, size: 20),
                  const SizedBox(width: 4),
                  Text('$_myCoins', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                ],
              ),
            ),
          ),
        ],
      ),
      body: GridView.builder(
        padding: const EdgeInsets.all(16),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 0.85,
        ),
        itemCount: _gifts.length,
        itemBuilder: (context, i) {
          final g = _gifts[i];
          return GestureDetector(
            onTap: () => _openSendGiftDialog(g),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF17212B),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(g['image_url'] ?? '🎁', style: const TextStyle(fontSize: 48)),
                  const SizedBox(height: 8),
                  Text(g['name'] ?? '', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold)),
                  if (g['is_nft'] == true)
                    const Text('Редкий подарок', style: TextStyle(color: Colors.amber, fontSize: 11)),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFF5288C1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text('🎁 ${g['price_coins']} монет', style: const TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
          );
        },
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
    final userId = supabase.auth.currentUser?.id;
    if (userId == null) return;
    final p = await supabase.from('profiles').select().eq('id', userId).maybeSingle();
    final g = await supabase.from('user_gifts').select('*, gifts_catalog(*)').eq('owner_id', userId);
    if (mounted) {
      setState(() {
        _profile = p;
        _myGifts = List<Map<String, dynamic>>.from(g);
      });
    }
  }

  void _editUsername() {
    final ctrl = TextEditingController(text: _profile?['username'] ?? '');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF17212B),
        title: const Text('Изменить @username'),
        content: TextField(controller: ctrl, decoration: const InputDecoration(hintText: 'Новый юзернейм')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Отмена')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF5288C1)),
            onPressed: () async {
              final val = ctrl.text.trim().replaceAll('@', '').toLowerCase();
              Navigator.pop(ctx);
              if (val.isEmpty) return;
              try {
                await supabase.from('profiles').update({'username': val}).eq('id', supabase.auth.currentUser!.id);
                _loadData();
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Этот ник уже занят!')));
                }
              }
            },
            child: const Text('Сохранить'),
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
        backgroundColor: const Color(0xFF17212B),
        title: const Text('Код-пароль (4 цифры)'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          maxLength: 4,
          decoration: const InputDecoration(hintText: 'Оставьте пустым для отключения'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Отмена')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF5288C1)),
            onPressed: () {
              final pin = ctrl.text.trim();
              appSettings.setPin(pin.length == 4 ? pin : null);
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(pin.length == 4 ? 'Код-пароль установлен!' : 'Код-пароль отключён')),
              );
            },
            child: const Text('ОК'),
          ),
        ],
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
            decoration: BoxDecoration(color: const Color(0xFF17212B), borderRadius: BorderRadius.circular(16)),
            child: Column(
              children: [
                const CircleAvatar(radius: 36, backgroundColor: Color(0xFF5288C1), child: Icon(Icons.person, size: 36, color: Colors.white)),
                const SizedBox(height: 10),
                Text(username != null ? '@$username' : 'Ник не задан', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                Text(email, style: const TextStyle(color: Color(0xFF6C7883))),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.monetization_on, color: Colors.amber),
                    const SizedBox(width: 6),
                    Text('$coins монет', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  ],
                ),
                if (_myGifts.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  const Text('Подарки в профиле:', style: TextStyle(color: Color(0xFF6C7883), fontSize: 13)),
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
                            color: const Color(0xFF0E1621),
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
            decoration: BoxDecoration(color: const Color(0xFF17212B), borderRadius: BorderRadius.circular(16)),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.alternate_email, color: Color(0xFF5288C1)),
                  title: const Text('Изменить @username'),
                  subtitle: Text(username != null ? '@$username' : 'Нажмите, чтобы выбрать'),
                  onTap: _editUsername,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.lock, color: Colors.greenAccent),
                  title: const Text('Конфиденциальность и код-пароль'),
                  subtitle: Text(appSettings.pinCode != null ? 'Код-пароль включён' : 'Установить PIN-код на вход'),
                  onTap: _setPinDialog,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.block, color: Colors.redAccent),
                  title: const Text('Заблокированные контакты'),
                  subtitle: const Text('Управление чёрным списком'),
                  onTap: () async {
                    final myId = supabase.auth.currentUser!.id;
                    final list = await supabase
                        .from('blocked_users')
                        .select('blocked_id, profiles!blocked_users_blocked_id_fkey(email, username)')
                        .eq('blocker_id', myId);
                    if (!mounted) return;
                    showDialog(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        backgroundColor: const Color(0xFF17212B),
                        title: const Text('Чёрный список'),
                        content: SizedBox(
                          width: double.maxFinite,
                          child: list.isEmpty
                              ? const Text('Список пуст')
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
                                          Navigator.pop(ctx);
                                        },
                                        child: const Text('Разблокировать'),
                                      ),
                                    );
                                  },
                                ),
                        ),
                      ),
                    );
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.language, color: Colors.purpleAccent),
                  title: const Text('Язык / Language'),
                  subtitle: Text(appSettings.lang == 'ru' ? 'Русский' : 'English'),
                  onTap: () {
                    appSettings.setLang(appSettings.lang == 'ru' ? 'en' : 'ru');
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
