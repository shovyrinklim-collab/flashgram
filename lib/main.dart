import 'dart:async';
import 'dart:io';
import 'package:audioplayers/audioplayers.dart';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:video_player/video_player.dart';

const String _kProjectRef = 'ljmoejwbzymyjsfqincl';
const String kSupabaseUrl = String.fromEnvironment(
  'SUPABASE_URL',
  defaultValue: 'https://$_kProjectRef.supabase.co',
);

const String kSupabaseAnonKey = String.fromEnvironment(
  'SUPABASE_ANON_KEY',
  defaultValue: 'sb_publishable_OjMKqSmebPmvEvL_Y-wWcw_9xoF8yVT',
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: kSupabaseUrl,
    anonKey: kSupabaseAnonKey,
  );
  final prefs = await SharedPreferences.getInstance();
  runApp(FlashgramApp(prefs: prefs));
}

SupabaseClient get supabase => Supabase.instance.client;

int calcGiftRefund(int price) => (price * 0.85).round();

class AppSettings extends ChangeNotifier {
  final SharedPreferences prefs;

  AppSettings(this.prefs) {
    _themeName = prefs.getString('fg_theme') ?? 'blue';
    _lang = prefs.getString('fg_lang') ?? 'ru';
    _wallpaperPath = prefs.getString('fg_wallpaper');
    _pinCode = prefs.getString('fg_pin');
  }

  String _themeName = 'blue';
  String _lang = 'ru';
  String? _wallpaperPath;
  String? _pinCode;

  String get themeName => _themeName;
  String get lang => _lang;
  String? get wallpaperPath => _wallpaperPath;
  String? get pinCode => _pinCode;
  bool get hasPin => _pinCode != null && _pinCode!.length == 4;

  void setTheme(String value) {
    _themeName = value;
    prefs.setString('fg_theme', value);
    notifyListeners();
  }

  void setLang(String value) {
    _lang = value;
    prefs.setString('fg_lang', value);
    notifyListeners();
  }

  void setWallpaper(String? path) {
    _wallpaperPath = path;
    if (path == null) {
      prefs.remove('fg_wallpaper');
    } else {
      prefs.setString('fg_wallpaper', path);
    }
    notifyListeners();
  }

  void setPin(String? pin) {
    _pinCode = pin;
    if (pin == null || pin.isEmpty) {
      prefs.remove('fg_pin');
    } else {
      prefs.setString('fg_pin', pin);
    }
    notifyListeners();
  }

  String t(String ru, String en) => _lang == 'en' ? en : ru;

  ThemeData get themeData {
    switch (_themeName) {
      case 'amoled':
        return ThemeData(
          brightness: Brightness.dark,
          scaffoldBackgroundColor: const Color(0xFF000000),
          primaryColor: const Color(0xFF2AABEE),
          colorScheme: const ColorScheme.dark(
            primary: Color(0xFF2AABEE),
            secondary: Color(0xFF2AABEE),
            surface: Color(0xFF101010),
          ),
          appBarTheme: const AppBarTheme(
            backgroundColor: Color(0xFF0B0B0B),
            elevation: 0,
          ),
          cardColor: const Color(0xFF121212),
          useMaterial3: true,
        );
      case 'light':
        return ThemeData(
          brightness: Brightness.light,
          scaffoldBackgroundColor: const Color(0xFFF3F6FA),
          primaryColor: const Color(0xFF2AABEE),
          colorScheme: const ColorScheme.light(
            primary: Color(0xFF2AABEE),
            secondary: Color(0xFF229ED9),
            surface: Colors.white,
          ),
          appBarTheme: const AppBarTheme(
            backgroundColor: Color(0xFF2AABEE),
            foregroundColor: Colors.white,
            elevation: 0,
          ),
          cardColor: Colors.white,
          useMaterial3: true,
        );
      case 'purple':
        return ThemeData(
          brightness: Brightness.dark,
          scaffoldBackgroundColor: const Color(0xFF130F26),
          primaryColor: const Color(0xFF9B6BFF),
          colorScheme: const ColorScheme.dark(
            primary: Color(0xFF9B6BFF),
            secondary: Color(0xFFC084FC),
            surface: Color(0xFF1E1938),
          ),
          appBarTheme: const AppBarTheme(
            backgroundColor: Color(0xFF1B1533),
            elevation: 0,
          ),
          cardColor: const Color(0xFF211B3D),
          useMaterial3: true,
        );
      case 'blue':
      default:
        return ThemeData(
          brightness: Brightness.dark,
          scaffoldBackgroundColor: const Color(0xFF0E1621),
          primaryColor: const Color(0xFF2AABEE),
          colorScheme: const ColorScheme.dark(
            primary: Color(0xFF2AABEE),
            secondary: Color(0xFF5288C1),
            surface: Color(0xFF17212B),
          ),
          appBarTheme: const AppBarTheme(
            backgroundColor: Color(0xFF17212B),
            elevation: 0,
          ),
          cardColor: const Color(0xFF17212B),
          useMaterial3: true,
        );
    }
  }
}

class FlashgramApp extends StatefulWidget {
  final SharedPreferences prefs;
  const FlashgramApp({super.key, required this.prefs});

  @override
  State<FlashgramApp> createState() => _FlashgramAppState();
}

class _FlashgramAppState extends State<FlashgramApp> {
  late final AppSettings settings;
  bool _unlocked = false;

  @override
  void initState() {
    super.initState();
    settings = AppSettings(widget.prefs);
    _unlocked = !settings.hasPin;
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: settings,
      builder: (context, _) {
        return MaterialApp(
          title: 'Flashgram',
          debugShowCheckedModeBanner: false,
          theme: settings.themeData,
          home: !_unlocked
              ? PinLockScreen(
                  settings: settings,
                  onUnlocked: () => setState(() => _unlocked = true),
                )
              : AuthGate(settings: settings),
        );
      },
    );
  }
}

class PinLockScreen extends StatefulWidget {
  final AppSettings settings;
  final VoidCallback onUnlocked;
  const PinLockScreen({
    super.key,
    required this.settings,
    required this.onUnlocked,
  });

  @override
  State<PinLockScreen> createState() => _PinLockScreenState();
}

class _PinLockScreenState extends State<PinLockScreen> {
  String _input = '';
  String _error = '';

  void _onDigit(String digit) {
    if (_input.length >= 4) return;
    setState(() {
      _error = '';
      _input += digit;
    });
    if (_input.length == 4) {
      if (_input == widget.settings.pinCode) {
        widget.onUnlocked();
      } else {
        setState(() {
          _error = widget.settings.t('Неверный PIN-код', 'Wrong PIN code');
          _input = '';
        });
      }
    }
  }

  void _onBackspace() {
    if (_input.isEmpty) return;
    setState(() {
      _input = _input.substring(0, _input.length - 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.settings;
    return Scaffold(
      body: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.lock_outline, size: 54, color: Color(0xFF2AABEE)),
            const SizedBox(height: 16),
            Text(
              s.t('Введите PIN-код Flashgram', 'Enter Flashgram PIN'),
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(4, (index) {
                final filled = index < _input.length;
                return Container(
                  margin: const EdgeInsets.symmetric(horizontal: 10),
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: filled
                        ? Theme.of(context).colorScheme.primary
                        : Colors.grey.withOpacity(0.35),
                  ),
                );
              }),
            ),
            if (_error.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(_error, style: const TextStyle(color: Colors.redAccent)),
            ],
            const SizedBox(height: 36),
            for (final row in [
              ['1', '2', '3'],
              ['4', '5', '6'],
              ['7', '8', '9'],
              ['', '0', 'del'],
            ])
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: row.map((key) {
                    if (key.isEmpty) {
                      return const SizedBox(width: 84, height: 64);
                    }
                    if (key == 'del') {
                      return SizedBox(
                        width: 84,
                        height: 64,
                        child: IconButton(
                          onPressed: _onBackspace,
                          icon: const Icon(Icons.backspace_outlined),
                        ),
                      );
                    }
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: SizedBox(
                        width: 64,
                        height: 64,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            shape: const CircleBorder(),
                            padding: EdgeInsets.zero,
                          ),
                          onPressed: () => _onDigit(key),
                          child: Text(
                            key,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class AuthGate extends StatelessWidget {
  final AppSettings settings;
  const AuthGate({super.key, required this.settings});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: supabase.auth.onAuthStateChange,
      builder: (context, snapshot) {
        final session = supabase.auth.currentSession;
        if (session == null) {
          return AuthScreen(settings: settings);
        }
        return MainHomeScreen(settings: settings);
      },
    );
  }
}

class AuthScreen extends StatefulWidget {
  final AppSettings settings;
  const AuthScreen({super.key, required this.settings});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _usernameCtrl = TextEditingController();
  bool _isLogin = true;
  bool _loading = false;

  Future<void> _submit() async {
    final s = widget.settings;
    final email = _emailCtrl.text.trim();
    final password = _passwordCtrl.text.trim();
    final rawUsername = _usernameCtrl.text
        .trim()
        .replaceAll('@', '')
        .replaceAll(RegExp(r'\s+'), '_');

    if (email.isEmpty || password.length < 6) {
      _showSnack(
        s.t(
          'Введите email и пароль (минимум 6 символов)',
          'Enter email and password (min 6 chars)',
        ),
      );
      return;
    }

    setState(() => _loading = true);
    try {
      if (_isLogin) {
        await supabase.auth.signInWithPassword(
          email: email,
          password: password,
        );
      } else {
        final res = await supabase.auth.signUp(
          email: email,
          password: password,
          data: {
            if (rawUsername.isNotEmpty) 'username': rawUsername,
          },
        );
        final user = res.user;
        if (user != null) {
          final uname = rawUsername.isNotEmpty
              ? rawUsername
              : 'user_${user.id.substring(0, 6)}';
          await supabase.from('profiles').upsert({
            'id': user.id,
            'email': email,
            'username': uname,
            'coins': 100,
          });
        }
      }
    } on AuthException catch (e) {
      _showSnack(e.message);
    } catch (e) {
      _showSnack(e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showSnack(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _usernameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.settings;
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 84,
                  height: 84,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [Color(0xFF2AABEE), Color(0xFF229ED9)],
                    ),
                  ),
                  child: const Icon(
                    Icons.send_rounded,
                    color: Colors.white,
                    size: 42,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Flashgram',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                Text(
                  _isLogin
                      ? s.t('Вход в аккаунт', 'Sign in to your account')
                      : s.t(
                          'Регистрация (+100 монет бонус)',
                          'Sign up (+100 coins bonus)',
                        ),
                  style: TextStyle(color: Colors.grey.shade400),
                ),
                const SizedBox(height: 28),
                if (!_isLogin) ...[
                  TextField(
                    controller: _usernameCtrl,
                    decoration: InputDecoration(
                      labelText:
                          s.t('Никнейм (@username)', 'Username (@username)'),
                      prefixIcon: const Icon(Icons.alternate_email),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
                TextField(
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    labelText: 'Email',
                    prefixIcon: const Icon(Icons.email_outlined),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _passwordCtrl,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: s.t('Пароль', 'Password'),
                    prefixIcon: const Icon(Icons.lock_outline),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2AABEE),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: _loading ? null : _submit,
                    child: _loading
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            _isLogin
                                ? s.t('Войти', 'Sign In')
                                : s.t('Создать аккаунт', 'Create Account'),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () => setState(() => _isLogin = !_isLogin),
                  child: Text(
                    _isLogin
                        ? s.t(
                            'Нет аккаунта? Зарегистрироваться',
                            'No account? Sign up',
                          )
                        : s.t(
                            'Уже есть аккаунт? Войти',
                            'Have an account? Sign in',
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class MainHomeScreen extends StatefulWidget {
  final AppSettings settings;
  const MainHomeScreen({super.key, required this.settings});

  @override
  State<MainHomeScreen> createState() => _MainHomeScreenState();
}

class _MainHomeScreenState extends State<MainHomeScreen> {
  Map<String, dynamic>? _myProfile;
  List<Map<String, dynamic>> _chats = [];
  bool _loadingChats = true;

  String get _myId => supabase.auth.currentUser!.id;

  @override
  void initState() {
    super.initState();
    _initData();
  }

  Future<void> _initData() async {
    await _ensureMyProfile();
    await _loadChats();
  }

  Future<void> _ensureMyProfile() async {
    try {
      final existing = await supabase
          .from('profiles')
          .select()
          .eq('id', _myId)
          .maybeSingle();

      if (existing != null) {
        if (mounted) setState(() => _myProfile = existing);
        return;
      }

      final email = supabase.auth.currentUser?.email ?? '';
      final fallbackName = 'user_${_myId.substring(0, 6)}';
      final inserted = await supabase
          .from('profiles')
          .upsert({
            'id': _myId,
            'email': email,
            'username': fallbackName,
            'coins': 100,
          })
          .select()
          .single();

      if (mounted) setState(() => _myProfile = inserted);
    } catch (_) {}
  }

  Future<void> _loadChats() async {
    if (mounted) setState(() => _loadingChats = true);
    try {
      final myMemberships = await supabase
          .from('chat_members')
          .select('chat_id')
          .eq('user_id', _myId);

      final chatIds = (myMemberships as List)
          .map((e) => e['chat_id'].toString())
          .toSet()
          .toList();

      if (chatIds.isEmpty) {
        if (mounted) {
          setState(() {
            _chats = [];
            _loadingChats = false;
          });
        }
        return;
      }

      final allMembers = await supabase
          .from('chat_members')
          .select('chat_id, user_id')
          .inFilter('chat_id', chatIds);

      final peerIds = <String>{};
      final chatToPeerId = <String, String>{};

      for (final row in (allMembers as List)) {
        final cid = row['chat_id'].toString();
        final uid = row['user_id'].toString();
        if (uid != _myId) {
          peerIds.add(uid);
          chatToPeerId[cid] = uid;
        }
      }

      Map<String, Map<String, dynamic>> profilesMap = {};
      if (peerIds.isNotEmpty) {
        final profiles = await supabase
            .from('profiles')
            .select()
            .inFilter('id', peerIds.toList());
        for (final p in (profiles as List)) {
          profilesMap[p['id'].toString()] = Map<String, dynamic>.from(p);
        }
      }

      final List<Map<String, dynamic>> loaded = [];
      for (final cid in chatIds) {
        final peerId = chatToPeerId[cid];
        final peer = peerId != null ? profilesMap[peerId] : null;

        final lastMsgList = await supabase
            .from('messages')
            .select()
            .eq('chat_id', cid)
            .order('created_at', ascending: false)
            .limit(1);

        final lastMsg = (lastMsgList as List).isNotEmpty
            ? Map<String, dynamic>.from(lastMsgList.first)
            : null;

        loaded.add({
          'chat_id': cid,
          'peer': peer,
          'last_message': lastMsg,
        });
      }

      loaded.sort((a, b) {
        final aTime = a['last_message']?['created_at']?.toString() ?? '';
        final bTime = b['last_message']?['created_at']?.toString() ?? '';
        return bTime.compareTo(aTime);
      });

      if (mounted) {
        setState(() {
          _chats = loaded;
          _loadingChats = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loadingChats = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка загрузки чатов: $e')),
        );
      }
    }
  }

  Future<void> _openNewChatDialog() async {
    final s = widget.settings;
    final queryCtrl = TextEditingController();
    List<Map<String, dynamic>> results = [];
    bool searching = false;
    String? errorText;

    await showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            Future<void> searchUsers() async {
              final raw = queryCtrl.text.trim();
              if (raw.isEmpty) return;
              final clean = raw.startsWith('@') ? raw.substring(1) : raw;

              setDialogState(() {
                searching = true;
                errorText = null;
              });

              try {
                final res = await supabase
                    .from('profiles')
                    .select()
                    .neq('id', _myId)
                    .or('username.ilike.%$clean%,email.ilike.%$clean%')
                    .limit(15);

                setDialogState(() {
                  results = List<Map<String, dynamic>>.from(res as List);
                  searching = false;
                  if (results.isEmpty) {
                    errorText = s.t(
                      'Пользователи не найдены',
                      'No users found',
                    );
                  }
                });
              } catch (e) {
                setDialogState(() {
                  searching = false;
                  errorText = e.toString();
                });
              }
            }

            return AlertDialog(
              title: Text(s.t('Новый чат', 'New Chat')),
              content: SizedBox(
                width: 360,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: queryCtrl,
                      onSubmitted: (_) => searchUsers(),
                      decoration: InputDecoration(
                        hintText: s.t(
                          'Введите @username или email',
                          'Enter @username or email',
                        ),
                        suffixIcon: IconButton(
                          icon: const Icon(Icons.search),
                          onPressed: searchUsers,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (searching)
                      const Padding(
                        padding: EdgeInsets.all(16),
                        child: CircularProgressIndicator(),
                      )
                    else if (errorText != null)
                      Padding(
                        padding: const EdgeInsets.all(8),
                        child: Text(
                          errorText!,
                          style: const TextStyle(color: Colors.redAccent),
                        ),
                      )
                    else
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 260),
                        child: ListView.builder(
                          shrinkWrap: true,
                          itemCount: results.length,
                          itemBuilder: (context, index) {
                            final user = results[index];
                            final uname =
                                user['username']?.toString() ?? 'user';
                            final email = user['email']?.toString() ?? '';
                            final av = user['avatar_url']?.toString();
                            return ListTile(
                              leading: CircleAvatar(
                                backgroundColor: const Color(0xFF2AABEE),
                                backgroundImage: (av != null && av.isNotEmpty)
                                    ? NetworkImage(av)
                                    : null,
                                child: (av == null || av.isEmpty)
                                    ? Text(
                                        uname.isNotEmpty
                                            ? uname[0].toUpperCase()
                                            : '?',
                                        style: const TextStyle(
                                          color: Colors.white,
                                        ),
                                      )
                                    : null,
                              ),
                              title: Text('@$uname'),
                              subtitle: Text(email),
                              onTap: () async {
                                Navigator.pop(ctx);
                                await _startOrOpenDirectChat(user);
                              },
                            );
                          },
                        ),
                      ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(s.t('Закрыть', 'Close')),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _startOrOpenDirectChat(Map<String, dynamic> peer) async {
    final peerId = peer['id'].toString();
    try {
      final myChats = await supabase
          .from('chat_members')
          .select('chat_id')
          .eq('user_id', _myId);

      final myChatIds =
          (myChats as List).map((e) => e['chat_id'].toString()).toSet();

      String? existingChatId;
      if (myChatIds.isNotEmpty) {
        final peerChats = await supabase
            .from('chat_members')
            .select('chat_id')
            .eq('user_id', peerId)
            .inFilter('chat_id', myChatIds.toList());

        if ((peerChats as List).isNotEmpty) {
          existingChatId = peerChats.first['chat_id'].toString();
        }
      }

      String chatId;
      if (existingChatId != null) {
        chatId = existingChatId;
      } else {
        final newChat = await supabase
            .from('chats')
            .insert({'is_group': false})
            .select()
            .single();
        chatId = newChat['id'].toString();

        await supabase.from('chat_members').insert([
          {'chat_id': chatId, 'user_id': _myId},
          {'chat_id': chatId, 'user_id': peerId},
        ]);
      }

      await _loadChats();
      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChatRoomScreen(
            chatId: chatId,
            peer: peer,
            settings: widget.settings,
            onProfileUpdated: _ensureMyProfile,
          ),
        ),
      );
      await _loadChats();
      await _ensureMyProfile();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Ошибка создания чата: $e')),
      );
    }
  }

  String _formatLastMessagePreview(Map<String, dynamic>? msg) {
    final s = widget.settings;
    if (msg == null) return s.t('Нет сообщений', 'No messages yet');
    final mediaType = msg['media_type']?.toString();
    if (mediaType == 'gift') {
      final raw = msg['media_url']?.toString() ?? '';
      final parts = raw.split('|');
      final emoji = parts.isNotEmpty ? parts[0] : '🎁';
      final title = parts.length > 1 ? parts[1] : s.t('Подарок', 'Gift');
      return '$emoji $title';
    }
    if (mediaType == 'voice') {
      return s.t('🎤 Голосовое сообщение', '🎤 Voice message');
    }
    if (mediaType == 'video_note') {
      return s.t('🎥 Видеосообщение', '🎥 Video message');
    }
    if (mediaType == 'image') {
      return s.t('📷 Фотография', '📷 Photo');
    }
    final content = msg['content']?.toString() ?? '';
    return content.isEmpty ? s.t('Сообщение', 'Message') : content;
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.settings;
    final myUsername = _myProfile?['username']?.toString() ?? 'user';
    final myCoins = _myProfile?['coins'] ?? 0;
    final myAvatarUrl = _myProfile?['avatar_url']?.toString();

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Flashgram',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.amber.withOpacity(0.18),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.amber.withOpacity(0.5)),
            ),
            child: Row(
              children: [
                const Icon(Icons.monetization_on, color: Colors.amber, size: 18),
                const SizedBox(width: 4),
                Text(
                  '$myCoins',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.amber,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: s.t('Обновить', 'Refresh'),
            icon: const Icon(Icons.refresh),
            onPressed: _initData,
          ),
        ],
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            UserAccountsDrawerHeader(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF2AABEE), Color(0xFF1E88E5)],
                ),
              ),
              currentAccountPicture: CircleAvatar(
                backgroundColor: Colors.white,
                backgroundImage:
                    (myAvatarUrl != null && myAvatarUrl.isNotEmpty)
                        ? NetworkImage(myAvatarUrl)
                        : null,
                child: (myAvatarUrl == null || myAvatarUrl.isEmpty)
                    ? Text(
                        myUsername.isNotEmpty
                            ? myUsername[0].toUpperCase()
                            : 'F',
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF2AABEE),
                        ),
                      )
                    : null,
              ),
              accountName: Text(
                '@$myUsername',
                style:
                    const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              accountEmail: Text(
                '${supabase.auth.currentUser?.email ?? ''} • $myCoins 🪙',
              ),
            ),
            ListTile(
              leading: const Icon(Icons.person_outline),
              title: Text(s.t('Настройки профиля', 'Profile Settings')),
              onTap: () async {
                Navigator.pop(context);
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ProfileSettingsScreen(
                      settings: s,
                      profile: _myProfile,
                      onUpdated: _ensureMyProfile,
                    ),
                  ),
                );
                await _ensureMyProfile();
              },
            ),
            ListTile(
              leading: const Icon(Icons.card_giftcard, color: Colors.amber),
              title: Text(s.t('Мои подарки', 'My Gifts')),
              onTap: () async {
                Navigator.pop(context);
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => MyGiftsScreen(
                      settings: s,
                      onBalanceChanged: _ensureMyProfile,
                    ),
                  ),
                );
                await _ensureMyProfile();
              },
            ),
            ListTile(
              leading: const Icon(Icons.block, color: Colors.redAccent),
              title: Text(s.t('Чёрный список', 'Blocked Users')),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => BlockedUsersScreen(settings: s),
                  ),
                );
              },
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.redAccent),
              title: Text(s.t('Выйти из аккаунта', 'Sign Out')),
              onTap: () async {
                Navigator.pop(context);
                await supabase.auth.signOut();
              },
            ),
          ],
        ),
      ),
      body: _loadingChats
          ? const Center(child: CircularProgressIndicator())
          : _chats.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.chat_bubble_outline,
                        size: 64,
                        color: Colors.grey.shade600,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        s.t('У вас пока нет чатов', 'No chats yet'),
                        style: const TextStyle(fontSize: 17),
                      ),
                      const SizedBox(height: 8),
                      ElevatedButton.icon(
                        onPressed: _openNewChatDialog,
                        icon: const Icon(Icons.search),
                        label: Text(
                          s.t(
                            'Найти друга по @username',
                            'Find friend by @username',
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadChats,
                  child: ListView.separated(
                    itemCount: _chats.length,
                    separatorBuilder: (_, __) => Divider(
                      height: 1,
                      indent: 76,
                      color: Colors.grey.withOpacity(0.15),
                    ),
                    itemBuilder: (context, index) {
                      final item = _chats[index];
                      final peer = item['peer'] as Map<String, dynamic>?;
                      final lastMsg =
                          item['last_message'] as Map<String, dynamic>?;
                      final uname =
                          peer?['username']?.toString() ?? 'Unknown';
                      final avatarUrl = peer?['avatar_url']?.toString();

                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 6,
                        ),
                        leading: CircleAvatar(
                          radius: 26,
                          backgroundColor: const Color(0xFF2AABEE),
                          backgroundImage:
                              (avatarUrl != null && avatarUrl.isNotEmpty)
                                  ? NetworkImage(avatarUrl)
                                  : null,
                          child: (avatarUrl == null || avatarUrl.isEmpty)
                              ? Text(
                                  uname.isNotEmpty
                                      ? uname[0].toUpperCase()
                                      : '?',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                  ),
                                )
                              : null,
                        ),
                        title: Text(
                          '@$uname',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        subtitle: Text(
                          _formatLastMessagePreview(lastMsg),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        onTap: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ChatRoomScreen(
                                chatId: item['chat_id'].toString(),
                                peer: peer ?? {'id': '', 'username': uname},
                                settings: s,
                                onProfileUpdated: _ensureMyProfile,
                              ),
                            ),
                          );
                          await _loadChats();
                          await _ensureMyProfile();
                        },
                      );
                    },
                  ),
                ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF2AABEE),
        foregroundColor: Colors.white,
        onPressed: _openNewChatDialog,
        child: const Icon(Icons.edit),
      ),
    );
  }
}
class ChatRoomScreen extends StatefulWidget {
  final String chatId;
  final Map<String, dynamic> peer;
  final AppSettings settings;
  final Future<void> Function()? onProfileUpdated;

  const ChatRoomScreen({
    super.key,
    required this.chatId,
    required this.peer,
    required this.settings,
    this.onProfileUpdated,
  });

  @override
  State<ChatRoomScreen> createState() => _ChatRoomScreenState();
}

class _ChatRoomScreenState extends State<ChatRoomScreen>
    with SingleTickerProviderStateMixin {
  final _msgCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  final AudioRecorder _audioRecorder = AudioRecorder();

  List<Map<String, dynamic>> _messages = [];
  RealtimeChannel? _channel;
  bool _isBlockedByMe = false;
  bool _amIBlocked = false;
  bool _sending = false;
  bool _hasText = false;

  bool _videoNoteMode = false;
  bool _isRecordingVoice = false;
  bool _isRecordingVideoNote = false;
  int _recordSeconds = 0;
  Timer? _recordTimer;
  CameraController? _cameraCtrl;

  late AnimationController _giftAnimCtrl;
  late Animation<double> _giftScaleAnim;
  late Animation<double> _giftFadeAnim;
  String? _animGiftEmoji;
  String? _animGiftTitle;

  String get _myId => supabase.auth.currentUser!.id;
  String get _peerId => widget.peer['id']?.toString() ?? '';

  @override
  void initState() {
    super.initState();
    _msgCtrl.addListener(() {
      final has = _msgCtrl.text.trim().isNotEmpty;
      if (has != _hasText) {
        setState(() => _hasText = has);
      }
    });

    _giftAnimCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );
    _giftScaleAnim = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 0.2, end: 1.25)
            .chain(CurveTween(curve: Curves.easeOutBack)),
        weight: 30,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 1.25, end: 1.0),
        weight: 20,
      ),
      TweenSequenceItem(
        tween: ConstantTween(1.0),
        weight: 30,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 1.0, end: 0.7),
        weight: 20,
      ),
    ]).animate(_giftAnimCtrl);

    _giftFadeAnim = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: 1.0), weight: 15),
      TweenSequenceItem(tween: ConstantTween(1.0), weight: 65),
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.0), weight: 20),
    ]).animate(_giftAnimCtrl);

    _loadBlockStatus();
    _loadMessages();
    _subscribeRealtime();
  }

  void _triggerGiftAnimation(String emoji, String title) {
    setState(() {
      _animGiftEmoji = emoji;
      _animGiftTitle = title;
    });
    _giftAnimCtrl.forward(from: 0.0).whenComplete(() {
      if (mounted) {
        setState(() {
          _animGiftEmoji = null;
          _animGiftTitle = null;
        });
      }
    });
  }

  Future<void> _loadBlockStatus() async {
    if (_peerId.isEmpty) return;
    try {
      final rows = await supabase
          .from('blocked_users')
          .select()
          .or(
            'and(blocker_id.eq.$_myId,blocked_id.eq.$_peerId),and(blocker_id.eq.$_peerId,blocked_id.eq.$_myId)',
          );

      bool byMe = false;
      bool byPeer = false;
      for (final r in (rows as List)) {
        if (r['blocker_id'].toString() == _myId &&
            r['blocked_id'].toString() == _peerId) {
          byMe = true;
        }
        if (r['blocker_id'].toString() == _peerId &&
            r['blocked_id'].toString() == _myId) {
          byPeer = true;
        }
      }
      if (mounted) {
        setState(() {
          _isBlockedByMe = byMe;
          _amIBlocked = byPeer;
        });
      }
    } catch (_) {}
  }

  Future<void> _toggleBlock() async {
    if (_peerId.isEmpty) return;
    try {
      if (_isBlockedByMe) {
        await supabase
            .from('blocked_users')
            .delete()
            .eq('blocker_id', _myId)
            .eq('blocked_id', _peerId);
      } else {
        await supabase.from('blocked_users').insert({
          'blocker_id': _myId,
          'blocked_id': _peerId,
        });
      }
      await _loadBlockStatus();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Ошибка: $e')),
      );
    }
  }

  Future<void> _loadMessages() async {
    try {
      final res = await supabase
          .from('messages')
          .select()
          .eq('chat_id', widget.chatId)
          .order('created_at', ascending: true);

      if (mounted) {
        setState(() {
          _messages = List<Map<String, dynamic>>.from(res as List);
        });
        _scrollToBottom();
      }
    } catch (_) {}
  }

  void _subscribeRealtime() {
    _channel = supabase
        .channel('chat_${widget.chatId}')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'messages',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'chat_id',
            value: widget.chatId,
          ),
          callback: (payload) {
            final newRow = Map<String, dynamic>.from(payload.newRecord);
            if (!mounted) return;
            final exists = _messages.any(
              (m) => m['id'].toString() == newRow['id'].toString(),
            );
            if (!exists) {
              setState(() {
                _messages.add(newRow);
              });
              _scrollToBottom();
              if (newRow['media_type']?.toString() == 'gift' &&
                  newRow['sender_id']?.toString() != _myId) {
                final parts =
                    (newRow['media_url']?.toString() ?? '').split('|');
                final emoji = parts.isNotEmpty ? parts[0] : '🎁';
                final title = parts.length > 1 ? parts[1] : 'Gift';
                _triggerGiftAnimation(emoji, title);
              }
            }
          },
        )
        .subscribe();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent + 140,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendTextMessage() async {
    final text = _msgCtrl.text.trim();
    if (text.isEmpty || _sending) return;
    if (_isBlockedByMe || _amIBlocked) return;

    _msgCtrl.clear();
    setState(() => _sending = true);
    try {
      await supabase.from('messages').insert({
        'chat_id': widget.chatId,
        'sender_id': _myId,
        'content': text,
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка отправки: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _sendImage() async {
    if (_isBlockedByMe || _amIBlocked) return;
    final picker = ImagePicker();
    final file = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
    );
    if (file == null) return;

    setState(() => _sending = true);
    try {
      final bytes = await file.readAsBytes();
      final ext = file.name.split('.').last;
      final path =
          '${widget.chatId}/${DateTime.now().millisecondsSinceEpoch}.$ext';

      await supabase.storage.from('chat_media').uploadBinary(
            path,
            bytes,
            fileOptions: FileOptions(contentType: 'image/$ext'),
          );

      final publicUrl =
          supabase.storage.from('chat_media').getPublicUrl(path);

      await supabase.from('messages').insert({
        'chat_id': widget.chatId,
        'sender_id': _myId,
        'content': '',
        'media_url': publicUrl,
        'media_type': 'image',
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка загрузки фото: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _startVoiceRecording() async {
    if (_isBlockedByMe || _amIBlocked || _sending) return;
    try {
      final hasPerm = await _audioRecorder.hasPermission();
      if (!hasPerm) return;

      final dir = await getTemporaryDirectory();
      final filePath =
          '${dir.path}/voice_${DateTime.now().millisecondsSinceEpoch}.m4a';

      await _audioRecorder.start(
        const RecordConfig(encoder: AudioEncoder.aacLc, bitRate: 64000),
        path: filePath,
      );

      HapticFeedback.mediumImpact();
      setState(() {
        _isRecordingVoice = true;
        _recordSeconds = 0;
      });

      _recordTimer?.cancel();
      _recordTimer = Timer.periodic(const Duration(seconds: 1), (t) {
        if (!mounted) return;
        setState(() => _recordSeconds++);
        if (_recordSeconds >= 120) {
          _stopAndSendVoice();
        }
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка микрофона: $e')),
        );
      }
    }
  }

  Future<void> _stopAndSendVoice({bool cancel = false}) async {
    if (!_isRecordingVoice) return;
    _recordTimer?.cancel();
    final duration = _recordSeconds;
    setState(() => _isRecordingVoice = false);

    try {
      final path = await _audioRecorder.stop();
      if (cancel || path == null || duration < 1) return;

      setState(() => _sending = true);
      final bytes = await File(path).readAsBytes();
      final storagePath =
          '${widget.chatId}/voice_${DateTime.now().millisecondsSinceEpoch}.m4a';

      await supabase.storage.from('chat_media').uploadBinary(
            storagePath,
            bytes,
            fileOptions: const FileOptions(contentType: 'audio/mp4'),
          );

      final publicUrl =
          supabase.storage.from('chat_media').getPublicUrl(storagePath);

      await supabase.from('messages').insert({
        'chat_id': widget.chatId,
        'sender_id': _myId,
        'content': '$duration',
        'media_url': publicUrl,
        'media_type': 'voice',
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка отправки ГС: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _startVideoNoteRecording() async {
    if (_isBlockedByMe || _amIBlocked || _sending) return;
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) return;

      final front = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );

      final ctrl = CameraController(
        front,
        ResolutionPreset.medium,
        enableAudio: true,
      );
      await ctrl.initialize();
      await ctrl.startVideoRecording();

      HapticFeedback.mediumImpact();
      if (!mounted) {
        await ctrl.dispose();
        return;
      }

      setState(() {
        _cameraCtrl = ctrl;
        _isRecordingVideoNote = true;
        _recordSeconds = 0;
      });

      _recordTimer?.cancel();
      _recordTimer = Timer.periodic(const Duration(seconds: 1), (t) {
        if (!mounted) return;
        setState(() => _recordSeconds++);
        if (_recordSeconds >= 60) {
          _stopAndSendVideoNote();
        }
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка камеры: $e')),
        );
      }
    }
  }

  Future<void> _stopAndSendVideoNote({bool cancel = false}) async {
    if (!_isRecordingVideoNote || _cameraCtrl == null) return;
    _recordTimer?.cancel();
    final ctrl = _cameraCtrl!;
    final duration = _recordSeconds;

    setState(() {
      _isRecordingVideoNote = false;
      _cameraCtrl = null;
    });

    try {
      final xfile = await ctrl.stopVideoRecording();
      await ctrl.dispose();
      if (cancel || duration < 1) return;

      setState(() => _sending = true);
      final bytes = await xfile.readAsBytes();
      final storagePath =
          '${widget.chatId}/circle_${DateTime.now().millisecondsSinceEpoch}.mp4';

      await supabase.storage.from('chat_media').uploadBinary(
            storagePath,
            bytes,
            fileOptions: const FileOptions(contentType: 'video/mp4'),
          );

      final publicUrl =
          supabase.storage.from('chat_media').getPublicUrl(storagePath);

      await supabase.from('messages').insert({
        'chat_id': widget.chatId,
        'sender_id': _myId,
        'content': '$duration',
        'media_url': publicUrl,
        'media_type': 'video_note',
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка отправки кружочка: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  String _formatDuration(int sec) {
    final m = (sec ~/ 60).toString().padLeft(2, '0');
    final s = (sec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Future<void> _openReceivedGiftAction(Map<String, dynamic> msg) async {
    final s = widget.settings;
    final raw = msg['media_url']?.toString() ?? '';
    final parts = raw.split('|');
    final emoji = parts.isNotEmpty && parts[0].isNotEmpty ? parts[0] : '🎁';
    final title = parts.length > 1 && parts[1].isNotEmpty
        ? parts[1]
        : s.t('Подарок', 'Gift');
    final price = int.tryParse(parts.length > 2 ? parts[2] : '0') ?? 0;
    final userGiftId = parts.length > 3 ? parts[3] : '';
    final createdAtStr = msg['created_at']?.toString() ?? '';

    Map<String, dynamic>? ugRow;
    try {
      if (userGiftId.isNotEmpty) {
        ugRow = await supabase
            .from('user_gifts')
            .select()
            .eq('id', userGiftId)
            .maybeSingle();
      } else {
        final list = await supabase
            .from('user_gifts')
            .select()
            .eq('user_id', _myId)
            .eq('sender_id', _peerId)
            .order('created_at', ascending: false)
            .limit(1);
        if ((list as List).isNotEmpty) {
          ugRow = Map<String, dynamic>.from(list.first);
        }
      }
    } catch (_) {}

    if (!mounted) return;
    if (ugRow == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            s.t('Подарок уже обработан или не найден', 'Gift not found'),
          ),
        ),
      );
      return;
    }

    await showGiftActionSheet(
      context: context,
      settings: s,
      userGiftId: ugRow['id'].toString(),
      emoji: emoji,
      title: title,
      price: price,
      note: ugRow['message_text']?.toString() ?? '',
      createdAtStr: ugRow['created_at']?.toString() ?? createdAtStr,
      isSold: ugRow['is_sold'] == true,
      isKept: ugRow['is_kept'] == true,
      onCompleted: () async {
        if (widget.onProfileUpdated != null) {
          await widget.onProfileUpdated!();
        }
      },
    );
  }

  Future<void> _openGiftShopSheet() async {
    if (_peerId.isEmpty) return;
    final s = widget.settings;

    List<Map<String, dynamic>> catalog = [];
    int myCoins = 0;

    try {
      final giftsRes = await supabase
          .from('gifts_catalog')
          .select()
          .order('price', ascending: true);
      catalog = List<Map<String, dynamic>>.from(giftsRes as List);

      final profileRes = await supabase
          .from('profiles')
          .select('coins')
          .eq('id', _myId)
          .single();
      myCoins = (profileRes['coins'] as num?)?.toInt() ?? 0;
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Ошибка каталога: $e')),
      );
      return;
    }

    if (!mounted) return;
    Map<String, dynamic>? selectedGift =
        catalog.isNotEmpty ? catalog.first : null;
    final noteCtrl = TextEditingController();
    bool buying = false;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 16,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        s.t('Отправить подарок', 'Send a Gift'),
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Chip(
                        avatar: const Icon(
                          Icons.monetization_on,
                          color: Colors.amber,
                          size: 18,
                        ),
                        label: Text(
                          '$myCoins',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: catalog.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: 0.92,
                    ),
                    itemBuilder: (_, index) {
                      final gift = catalog[index];
                      final isSelected = selectedGift?['id'] == gift['id'];
                      final emoji = gift['emoji']?.toString() ?? '🎁';
                      final title = gift['title']?.toString() ?? 'Gift';
                      final price = gift['price'] ?? 0;

                      return GestureDetector(
                        onTap: () => setSheetState(() => selectedGift = gift),
                        child: Container(
                          decoration: BoxDecoration(
                            color: isSelected
                                ? const Color(0xFF2AABEE).withOpacity(0.22)
                                : Theme.of(context).cardColor,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isSelected
                                  ? const Color(0xFF2AABEE)
                                  : Colors.grey.withOpacity(0.25),
                              width: isSelected ? 2 : 1,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                emoji,
                                style: const TextStyle(fontSize: 32),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '$price 🪙',
                                style: const TextStyle(
                                  color: Colors.amber,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: noteCtrl,
                    decoration: InputDecoration(
                      hintText: s.t(
                        'Подпись к подарку (необязательно)',
                        'Gift message (optional)',
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2AABEE),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: (selectedGift == null || buying)
                          ? null
                          : () async {
                              final price =
                                  (selectedGift!['price'] as num?)?.toInt() ??
                                      0;
                              if (myCoins < price) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      s.t(
                                        'Недостаточно монет!',
                                        'Not enough coins!',
                                      ),
                                    ),
                                  ),
                                );
                                return;
                              }

                              setSheetState(() => buying = true);
                              try {
                                final newBalance = myCoins - price;
                                await supabase
                                    .from('profiles')
                                    .update({'coins': newBalance})
                                    .eq('id', _myId);

                                final giftEmoji =
                                    selectedGift!['emoji']?.toString() ?? '🎁';
                                final giftTitle =
                                    selectedGift!['title']?.toString() ??
                                        'Gift';
                                final note = noteCtrl.text.trim();

                                final insertedUg = await supabase
                                    .from('user_gifts')
                                    .insert({
                                      'user_id': _peerId,
                                      'sender_id': _myId,
                                      'gift_id': selectedGift!['id'],
                                      'message_text': note,
                                    })
                                    .select('id')
                                    .single();

                                final ugId = insertedUg['id'].toString();

                                await supabase.from('messages').insert({
                                  'chat_id': widget.chatId,
                                  'sender_id': _myId,
                                  'content': note,
                                  'media_type': 'gift',
                                  'media_url':
                                      '$giftEmoji|$giftTitle|$price|$ugId',
                                });

                                if (widget.onProfileUpdated != null) {
                                  await widget.onProfileUpdated!();
                                }

                                if (ctx.mounted) Navigator.pop(ctx);
                                _triggerGiftAnimation(giftEmoji, giftTitle);
                              } catch (e) {
                                setSheetState(() => buying = false);
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Ошибка отправки: $e'),
                                    ),
                                  );
                                }
                              }
                            },
                      child: buying
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              selectedGift == null
                                  ? s.t('Выберите подарок', 'Select a gift')
                                  : '${s.t('Отправить за', 'Send for')} ${selectedGift!['price']} 🪙',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _openPeerProfile() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PeerProfileScreen(
          peer: widget.peer,
          settings: widget.settings,
          isBlockedByMe: _isBlockedByMe,
          onToggleBlock: () async {
            await _toggleBlock();
          },
          onSendGift: () async {
            Navigator.pop(context);
            await _openGiftShopSheet();
          },
        ),
      ),
    ).then((_) => _loadBlockStatus());
  }

  @override
  void dispose() {
    if (_channel != null) {
      supabase.removeChannel(_channel!);
    }
    _recordTimer?.cancel();
    _audioRecorder.dispose();
    _cameraCtrl?.dispose();
    _giftAnimCtrl.dispose();
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Widget _buildGiftCardMessage(Map<String, dynamic> msg, bool isMe) {
    final s = widget.settings;
    final raw = msg['media_url']?.toString() ?? '';
    final parts = raw.split('|');
    final emoji = parts.isNotEmpty && parts[0].isNotEmpty ? parts[0] : '🎁';
    final title = parts.length > 1 && parts[1].isNotEmpty
        ? parts[1]
        : s.t('Подарок', 'Gift');
    final price = parts.length > 2 ? parts[2] : '';
    final note = msg['content']?.toString() ?? '';
    final peerName = widget.peer['username']?.toString() ?? 'user';

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: GestureDetector(
        onTap: isMe ? null : () => _openReceivedGiftAction(msg),
        child: Container(
          width: 235,
          margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isMe
                  ? [const Color(0xFF2AABEE), const Color(0xFF1D6FA5)]
                  : [const Color(0xFF253241), const Color(0xFF1B2430)],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: Colors.amber.withOpacity(0.55),
              width: 1.3,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.22),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.22),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  isMe
                      ? s.t('Вы отправили подарок', 'You sent a gift')
                      : s.t('Подарок от @$peerName', 'Gift from @$peerName'),
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                emoji,
                style: const TextStyle(fontSize: 56),
              ),
              const SizedBox(height: 6),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (price.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  '$price 🪙',
                  style: const TextStyle(
                    color: Colors.amber,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ],
              if (note.isNotEmpty) ...[
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.18),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    note,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
              if (!isMe) ...[
                const SizedBox(height: 8),
                Text(
                  s.t(
                    'Нажмите, чтобы оставить или продать',
                    'Tap to keep or sell',
                  ),
                  style: TextStyle(
                    color: Colors.amber.shade200,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.settings;
    final uname = widget.peer['username']?.toString() ?? 'user';
    final avatarUrl = widget.peer['avatar_url']?.toString();
    final wallpaper = s.wallpaperPath;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: InkWell(
          onTap: _openPeerProfile,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 19,
                  backgroundColor: const Color(0xFF2AABEE),
                  backgroundImage:
                      (avatarUrl != null && avatarUrl.isNotEmpty)
                          ? NetworkImage(avatarUrl)
                          : null,
                  child: (avatarUrl == null || avatarUrl.isEmpty)
                      ? Text(
                          uname.isNotEmpty ? uname[0].toUpperCase() : '?',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '@$uname',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        s.t(
                          'нажмите, чтобы открыть профиль',
                          'tap to view profile',
                        ),
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.white.withOpacity(0.75),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          IconButton(
            tooltip: s.t('Подарить подарок', 'Send Gift'),
            icon: const Icon(Icons.card_giftcard, color: Colors.amber),
            onPressed: _openGiftShopSheet,
          ),
          PopupMenuButton<String>(
            onSelected: (val) {
              if (val == 'profile') _openPeerProfile();
              if (val == 'block') _toggleBlock();
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'profile',
                child: Text(s.t('Профиль собеседника', 'View Profile')),
              ),
              PopupMenuItem(
                value: 'block',
                child: Text(
                  _isBlockedByMe
                      ? s.t('Разблокировать', 'Unblock')
                      : s.t('Заблокировать', 'Block'),
                  style: const TextStyle(color: Colors.redAccent),
                ),
              ),
            ],
          ),
        ],
      ),
      body: Stack(
        children: [
          if (wallpaper != null && File(wallpaper).existsSync())
            Positioned.fill(
              child: Image.file(
                File(wallpaper),
                fit: BoxFit.cover,
              ),
            ),
          Column(
            children: [
              Expanded(
                child: ListView.builder(
                  controller: _scrollCtrl,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  itemCount: _messages.length,
                  itemBuilder: (context, index) {
                    final msg = _messages[index];
                    final isMe = msg['sender_id']?.toString() == _myId;
                    final mediaType = msg['media_type']?.toString();
                    final mediaUrl = msg['media_url']?.toString() ?? '';
                    final content = msg['content']?.toString() ?? '';

                    if (mediaType == 'gift') {
                      return _buildGiftCardMessage(msg, isMe);
                    }

                    if (mediaType == 'video_note' && mediaUrl.isNotEmpty) {
                      return Align(
                        alignment:
                            isMe ? Alignment.centerRight : Alignment.centerLeft,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: 6,
                            horizontal: 12,
                          ),
                          child: VideoNoteBubble(
                            url: mediaUrl,
                            durationSec: int.tryParse(content) ?? 0,
                          ),
                        ),
                      );
                    }

                    if (mediaType == 'voice' && mediaUrl.isNotEmpty) {
                      return Align(
                        alignment:
                            isMe ? Alignment.centerRight : Alignment.centerLeft,
                        child: VoiceMessageBubble(
                          url: mediaUrl,
                          isMe: isMe,
                          durationSec: int.tryParse(content) ?? 0,
                        ),
                      );
                    }

                    return Align(
                      alignment:
                          isMe ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.of(context).size.width * 0.76,
                        ),
                        margin: const EdgeInsets.symmetric(
                          vertical: 4,
                          horizontal: 10,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: isMe
                              ? const Color(0xFF2B5278)
                              : Theme.of(context).cardColor,
                          borderRadius: BorderRadius.only(
                            topLeft: const Radius.circular(16),
                            topRight: const Radius.circular(16),
                            bottomLeft: Radius.circular(isMe ? 16 : 4),
                            bottomRight: Radius.circular(isMe ? 4 : 16),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (mediaType == 'image' && mediaUrl.isNotEmpty)
                              ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: Image.network(
                                  mediaUrl,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            if (content.isNotEmpty)
                              Text(
                                content,
                                style: const TextStyle(fontSize: 15),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              if (_isBlockedByMe || _amIBlocked)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  color: Colors.redAccent.withOpacity(0.18),
                  child: Text(
                    _isBlockedByMe
                        ? s.t(
                            'Вы заблокировали этого пользователя',
                            'You blocked this user',
                          )
                        : s.t(
                            'Пользователь ограничил отправку сообщений',
                            'This user restricted messages',
                          ),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.redAccent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                )
              else
                SafeArea(
                  top: false,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 6,
                    ),
                    color: Theme.of(context).cardColor,
                    child: Row(
                      children: [
                        if (_isRecordingVoice || _isRecordingVideoNote) ...[
                          const Icon(
                            Icons.fiber_manual_record,
                            color: Colors.redAccent,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _formatDuration(_recordSeconds),
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const Spacer(),
                          TextButton(
                            onPressed: () {
                              if (_isRecordingVoice) {
                                _stopAndSendVoice(cancel: true);
                              } else {
                                _stopAndSendVideoNote(cancel: true);
                              }
                            },
                            child: Text(
                              s.t('Отмена', 'Cancel'),
                              style: const TextStyle(color: Colors.redAccent),
                            ),
                          ),
                          const SizedBox(width: 6),
                        ] else ...[
                          IconButton(
                            icon: const Icon(Icons.photo_outlined),
                            onPressed: _sending ? null : _sendImage,
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.card_giftcard,
                              color: Colors.amber,
                            ),
                            onPressed: _sending ? null : _openGiftShopSheet,
                          ),
                          Expanded(
                            child: TextField(
                              controller: _msgCtrl,
                              textInputAction: TextInputAction.send,
                              onSubmitted: (_) => _sendTextMessage(),
                              decoration: InputDecoration(
                                hintText: s.t('Сообщение...', 'Message...'),
                                border: InputBorder.none,
                              ),
                            ),
                          ),
                        ],
                        if (_hasText)
                          IconButton(
                            icon: const Icon(
                              Icons.send_rounded,
                              color: Color(0xFF2AABEE),
                            ),
                            onPressed: _sending ? null : _sendTextMessage,
                          )
                        else
                          GestureDetector(
                            onTap: () {
                              if (_isRecordingVoice || _isRecordingVideoNote) {
                                return;
                              }
                              setState(
                                () => _videoNoteMode = !_videoNoteMode,
                              );
                            },
                            onLongPressStart: (_) {
                              if (_videoNoteMode) {
                                _startVideoNoteRecording();
                              } else {
                                _startVoiceRecording();
                              }
                            },
                            onLongPressEnd: (_) {
                              if (_videoNoteMode) {
                                _stopAndSendVideoNote();
                              } else {
                                _stopAndSendVoice();
                              }
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              padding: EdgeInsets.all(
                                (_isRecordingVoice || _isRecordingVideoNote)
                                    ? 14
                                    : 10,
                              ),
                              decoration: BoxDecoration(
                                color: (_isRecordingVoice ||
                                        _isRecordingVideoNote)
                                    ? Colors.redAccent
                                    : const Color(0xFF2AABEE),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                _videoNoteMode
                                    ? Icons.videocam_rounded
                                    : Icons.mic_rounded,
                                color: Colors.white,
                                size: 22,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          if (_isRecordingVideoNote &&
              _cameraCtrl != null &&
              _cameraCtrl!.value.isInitialized)
            Positioned.fill(
              child: Container(
                color: Colors.black.withOpacity(0.55),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 240,
                        height: 240,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.redAccent,
                            width: 4,
                          ),
                        ),
                        child: ClipOval(
                          child: FittedBox(
                            fit: BoxFit.cover,
                            child: SizedBox(
                              width: _cameraCtrl!.value.previewSize?.height ??
                                  240,
                              height:
                                  _cameraCtrl!.value.previewSize?.width ?? 240,
                              child: CameraPreview(_cameraCtrl!),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.75),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          '● ${_formatDuration(_recordSeconds)} — ${s.t('отпустите для отправки', 'release to send')}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          if (_animGiftEmoji != null)
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _giftAnimCtrl,
                  builder: (context, _) {
                    return Opacity(
                      opacity: _giftFadeAnim.value,
                      child: Center(
                        child: Transform.scale(
                          scale: _giftScaleAnim.value,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 28,
                              vertical: 22,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(0.75),
                              borderRadius: BorderRadius.circular(28),
                              border: Border.all(
                                color: Colors.amber,
                                width: 2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.amber.withOpacity(0.45),
                                  blurRadius: 28,
                                  spreadRadius: 4,
                                ),
                              ],
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  _animGiftEmoji!,
                                  style: const TextStyle(fontSize: 84),
                                ),
                                if (_animGiftTitle != null) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    _animGiftTitle!,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }
}
class VoiceMessageBubble extends StatefulWidget {
  final String url;
  final bool isMe;
  final int durationSec;

  const VoiceMessageBubble({
    super.key,
    required this.url,
    required this.isMe,
    required this.durationSec,
  });

  @override
  State<VoiceMessageBubble> createState() => _VoiceMessageBubbleState();
}

class _VoiceMessageBubbleState extends State<VoiceMessageBubble> {
  final AudioPlayer _player = AudioPlayer();
  bool _playing = false;
  Duration _position = Duration.zero;
  Duration _total = Duration.zero;

  @override
  void initState() {
    super.initState();
    _total = Duration(seconds: widget.durationSec);
    _player.onPlayerStateChanged.listen((state) {
      if (!mounted) return;
      setState(() => _playing = state == PlayerState.playing);
    });
    _player.onPositionChanged.listen((pos) {
      if (!mounted) return;
      setState(() => _position = pos);
    });
    _player.onDurationChanged.listen((dur) {
      if (!mounted) return;
      if (dur.inSeconds > 0) {
        setState(() => _total = dur);
      }
    });
    _player.onPlayerComplete.listen((_) {
      if (!mounted) return;
      setState(() {
        _playing = false;
        _position = Duration.zero;
      });
    });
  }

  Future<void> _toggle() async {
    if (_playing) {
      await _player.pause();
    } else {
      await _player.play(UrlSource(widget.url));
    }
  }

  String _fmt(Duration d) {
    final m = (d.inSeconds ~/ 60).toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final maxMs = _total.inMilliseconds > 0 ? _total.inMilliseconds : 1;
    final progress = (_position.inMilliseconds / maxMs).clamp(0.0, 1.0);

    return Container(
      width: 235,
      margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: widget.isMe
            ? const Color(0xFF2B5278)
            : Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: _toggle,
            child: CircleAvatar(
              radius: 20,
              backgroundColor: const Color(0xFF2AABEE),
              child: Icon(
                _playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                color: Colors.white,
                size: 26,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LinearProgressIndicator(
                  value: progress,
                  minHeight: 4,
                  borderRadius: BorderRadius.circular(4),
                  backgroundColor: Colors.white24,
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    Color(0xFF2AABEE),
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  _playing ? _fmt(_position) : _fmt(_total),
                  style: const TextStyle(fontSize: 11, color: Colors.white70),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class VideoNoteBubble extends StatefulWidget {
  final String url;
  final int durationSec;

  const VideoNoteBubble({
    super.key,
    required this.url,
    required this.durationSec,
  });

  @override
  State<VideoNoteBubble> createState() => _VideoNoteBubbleState();
}

class _VideoNoteBubbleState extends State<VideoNoteBubble> {
  VideoPlayerController? _ctrl;
  bool _initialized = false;
  bool _playing = false;

  @override
  void initState() {
    super.initState();
    _initVideo();
  }

  Future<void> _initVideo() async {
    try {
      final c = VideoPlayerController.networkUrl(Uri.parse(widget.url));
      await c.initialize();
      await c.setLooping(true);
      if (!mounted) {
        await c.dispose();
        return;
      }
      setState(() {
        _ctrl = c;
        _initialized = true;
      });
    } catch (_) {}
  }

  Future<void> _togglePlay() async {
    if (_ctrl == null || !_initialized) return;
    if (_playing) {
      await _ctrl!.pause();
      setState(() => _playing = false);
    } else {
      await _ctrl!.play();
      setState(() => _playing = true);
    }
  }

  @override
  void dispose() {
    _ctrl?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final m = (widget.durationSec ~/ 60).toString().padLeft(2, '0');
    final s = (widget.durationSec % 60).toString().padLeft(2, '0');

    return GestureDetector(
      onTap: _togglePlay,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 205,
            height: 205,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.black87,
              border: Border.all(
                color: const Color(0xFF2AABEE),
                width: 2.5,
              ),
            ),
            child: ClipOval(
              child: _initialized && _ctrl != null
                  ? FittedBox(
                      fit: BoxFit.cover,
                      child: SizedBox(
                        width: _ctrl!.value.size.width,
                        height: _ctrl!.value.size.height,
                        child: VideoPlayer(_ctrl!),
                      ),
                    )
                  : const Center(
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
            ),
          ),
          if (!_playing)
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.5),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.play_arrow_rounded,
                color: Colors.white,
                size: 36,
              ),
            ),
          Positioned(
            bottom: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.6),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$m:$s',
                style: const TextStyle(color: Colors.white, fontSize: 11),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> showGiftActionSheet({
  required BuildContext context,
  required AppSettings settings,
  required String userGiftId,
  required String emoji,
  required String title,
  required int price,
  required String note,
  required String createdAtStr,
  required bool isSold,
  required bool isKept,
  Future<void> Function()? onCompleted,
}) async {
  final createdAt = DateTime.tryParse(createdAtStr)?.toUtc();
  final deadline = createdAt?.add(const Duration(days: 5));
  final now = DateTime.now().toUtc();
  final remaining = deadline != null ? deadline.difference(now) : Duration.zero;
  final canSell = !isSold && !isKept && remaining.inSeconds > 0;
  final refund = calcGiftRefund(price);

  String formatRemaining(Duration d) {
    if (d.inSeconds <= 0) {
      return settings.t('Срок продажи истёк', 'Sell period expired');
    }
    final days = d.inDays;
    final hours = d.inHours % 24;
    final mins = d.inMinutes % 60;
    if (days > 0) {
      return settings.t(
        'Осталось: $days дн. $hours ч.',
        'Time left: ${days}d ${hours}h',
      );
    }
    return settings.t(
      'Осталось: $hours ч. $mins мин.',
      'Time left: ${hours}h ${mins}m',
    );
  }

  bool processing = false;

  await showModalBottomSheet(
    context: context,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setSheetState) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(emoji, style: const TextStyle(fontSize: 72)),
                const SizedBox(height: 8),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${settings.t('Стоимость подарка', 'Gift value')}: $price 🪙',
                  style: const TextStyle(
                    color: Colors.amber,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                if (note.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.grey.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      note,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 14),
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                if (isSold)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.grey.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      settings.t(
                        'Подарок продан за $refund 🪙',
                        'Gift sold for $refund 🪙',
                      ),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  )
                else if (isKept || remaining.inSeconds <= 0)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.green.withOpacity(0.18),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      settings.t(
                        'Подарок сохранён в вашей коллекции',
                        'Gift saved in your collection',
                      ),
                      style: const TextStyle(
                        color: Colors.greenAccent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  )
                else ...[
                  Text(
                    formatRemaining(remaining),
                    style: TextStyle(
                      color: Colors.amber.shade300,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: processing
                              ? null
                              : () async {
                                  setSheetState(() => processing = true);
                                  try {
                                    await supabase
                                        .from('user_gifts')
                                        .update({'is_kept': true})
                                        .eq('id', userGiftId);
                                    if (onCompleted != null) {
                                      await onCompleted();
                                    }
                                    if (ctx.mounted) Navigator.pop(ctx);
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            settings.t(
                                              'Подарок оставлен на витрине!',
                                              'Gift kept on your profile!',
                                            ),
                                          ),
                                        ),
                                      );
                                    }
                                  } catch (e) {
                                    setSheetState(() => processing = false);
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(content: Text('Ошибка: $e')),
                                      );
                                    }
                                  }
                                },
                          icon: const Icon(Icons.check_circle_outline),
                          label: Text(
                            settings.t('Оставить', 'Keep'),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.amber.shade700,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: (!canSell || processing)
                              ? null
                              : () async {
                                  setSheetState(() => processing = true);
                                  try {
                                    final res = await supabase.rpc(
                                      'sell_user_gift',
                                      params: {'p_user_gift_id': userGiftId},
                                    );
                                    final earned =
                                        (res is Map && res['refund'] != null)
                                            ? res['refund']
                                            : refund;
                                    if (onCompleted != null) {
                                      await onCompleted();
                                    }
                                    if (ctx.mounted) Navigator.pop(ctx);
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            settings.t(
                                              'Подарок продан! Начислено +$earned 🪙',
                                              'Gift sold! Earned +$earned 🪙',
                                            ),
                                          ),
                                        ),
                                      );
                                    }
                                  } catch (e) {
                                    setSheetState(() => processing = false);
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text('Ошибка продажи: $e'),
                                        ),
                                      );
                                    }
                                  }
                                },
                          icon: const Icon(Icons.sell_outlined),
                          label: Text(
                            settings.t(
                              'Продать ($refund 🪙)',
                              'Sell ($refund 🪙)',
                            ),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          );
        },
      );
    },
  );
}
class PeerProfileScreen extends StatefulWidget {
  final Map<String, dynamic> peer;
  final AppSettings settings;
  final bool isBlockedByMe;
  final Future<void> Function() onToggleBlock;
  final Future<void> Function() onSendGift;

  const PeerProfileScreen({
    super.key,
    required this.peer,
    required this.settings,
    required this.isBlockedByMe,
    required this.onToggleBlock,
    required this.onSendGift,
  });

  @override
  State<PeerProfileScreen> createState() => _PeerProfileScreenState();
}

class _PeerProfileScreenState extends State<PeerProfileScreen> {
  late bool _blocked;
  bool _loadingGifts = true;
  List<Map<String, dynamic>> _receivedGifts = [];

  String get _peerId => widget.peer['id']?.toString() ?? '';

  @override
  void initState() {
    super.initState();
    _blocked = widget.isBlockedByMe;
    _loadPeerGifts();
  }

  Future<void> _loadPeerGifts() async {
    if (_peerId.isEmpty) {
      setState(() => _loadingGifts = false);
      return;
    }
    try {
      final userGiftsRes = await supabase
          .from('user_gifts')
          .select()
          .eq('user_id', _peerId)
          .eq('is_sold', false)
          .order('created_at', ascending: false);

      final userGifts = List<Map<String, dynamic>>.from(userGiftsRes as List);
      if (userGifts.isEmpty) {
        if (mounted) {
          setState(() {
            _receivedGifts = [];
            _loadingGifts = false;
          });
        }
        return;
      }

      final giftIds = userGifts
          .map((e) => e['gift_id'])
          .where((id) => id != null)
          .toSet()
          .toList();

      final senderIds = userGifts
          .map((e) => e['sender_id']?.toString())
          .where((id) => id != null && id.isNotEmpty)
          .cast<String>()
          .toSet()
          .toList();

      final catalogRes = await supabase
          .from('gifts_catalog')
          .select()
          .inFilter('id', giftIds);

      final catalogMap = <String, Map<String, dynamic>>{};
      for (final g in (catalogRes as List)) {
        catalogMap[g['id'].toString()] = Map<String, dynamic>.from(g);
      }

      final sendersMap = <String, String>{};
      if (senderIds.isNotEmpty) {
        final sendersRes = await supabase
            .from('profiles')
            .select('id, username')
            .inFilter('id', senderIds);
        for (final p in (sendersRes as List)) {
          sendersMap[p['id'].toString()] =
              p['username']?.toString() ?? 'user';
        }
      }

      final merged = userGifts.map((ug) {
        final gid = ug['gift_id']?.toString() ?? '';
        final sid = ug['sender_id']?.toString() ?? '';
        final cat = catalogMap[gid];
        return {
          'emoji': cat?['emoji']?.toString() ?? '🎁',
          'title': cat?['title']?.toString() ?? 'Gift',
          'price': cat?['price'] ?? 0,
          'message_text': ug['message_text']?.toString() ?? '',
          'sender_username': sendersMap[sid] ?? 'user',
        };
      }).toList();

      if (mounted) {
        setState(() {
          _receivedGifts = merged;
          _loadingGifts = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingGifts = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.settings;
    final uname = widget.peer['username']?.toString() ?? 'user';
    final email = widget.peer['email']?.toString() ?? '';
    final avatarUrl = widget.peer['avatar_url']?.toString();

    return Scaffold(
      appBar: AppBar(
        title: Text(s.t('Профиль', 'Profile')),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: Column(
              children: [
                CircleAvatar(
                  radius: 48,
                  backgroundColor: const Color(0xFF2AABEE),
                  backgroundImage:
                      (avatarUrl != null && avatarUrl.isNotEmpty)
                          ? NetworkImage(avatarUrl)
                          : null,
                  child: (avatarUrl == null || avatarUrl.isEmpty)
                      ? Text(
                          uname.isNotEmpty ? uname[0].toUpperCase() : '?',
                          style: const TextStyle(
                            fontSize: 36,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        )
                      : null,
                ),
                const SizedBox(height: 12),
                GestureDetector(
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: '@$uname'));
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          s.t('@$uname скопирован', '@$uname copied'),
                        ),
                      ),
                    );
                  },
                  child: Text(
                    '@$uname',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                if (email.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    email,
                    style: TextStyle(color: Colors.grey.shade400),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2AABEE),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () => widget.onSendGift(),
                  icon: const Icon(Icons.card_giftcard),
                  label: Text(
                    s.t('Подарить', 'Send Gift'),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor:
                        _blocked ? Colors.greenAccent : Colors.redAccent,
                    side: BorderSide(
                      color: _blocked ? Colors.greenAccent : Colors.redAccent,
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () async {
                    await widget.onToggleBlock();
                    setState(() => _blocked = !_blocked);
                  },
                  icon: Icon(_blocked ? Icons.lock_open : Icons.block),
                  label: Text(
                    _blocked
                        ? s.t('Разблокировать', 'Unblock')
                        : s.t('Заблокировать', 'Block'),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              const Icon(Icons.card_giftcard, color: Colors.amber, size: 20),
              const SizedBox(width: 8),
              Text(
                '${s.t('Подарки пользователя', 'User Gifts')} (${_receivedGifts.length})',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_loadingGifts)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: CircularProgressIndicator(),
              ),
            )
          else if (_receivedGifts.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Center(
                child: Text(
                  s.t(
                    'У пользователя пока нет подарков',
                    'No gifts received yet',
                  ),
                  style: TextStyle(color: Colors.grey.shade400),
                ),
              ),
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _receivedGifts.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 0.85,
              ),
              itemBuilder: (context, index) {
                final g = _receivedGifts[index];
                return GestureDetector(
                  onTap: () {
                    showDialog(
                      context: context,
                      builder: (_) => AlertDialog(
                        title: Text('${g['emoji']} ${g['title']}'),
                        content: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${s.t('Отправитель', 'From')}: @${g['sender_username']}',
                            ),
                            Text(
                              '${s.t('Стоимость', 'Value')}: ${g['price']} 🪙',
                            ),
                            if ((g['message_text'] as String).isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Text(
                                '${s.t('Подпись', 'Note')}: ${g['message_text']}',
                              ),
                            ],
                          ],
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: Text(s.t('Закрыть', 'Close')),
                          ),
                        ],
                      ),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Theme.of(context).cardColor,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Colors.amber.withOpacity(0.35),
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          g['emoji'].toString(),
                          style: const TextStyle(fontSize: 34),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          g['title'].toString(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '@${g['sender_username']}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.grey.shade400,
                          ),
                        ),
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

class ProfileSettingsScreen extends StatefulWidget {
  final AppSettings settings;
  final Map<String, dynamic>? profile;
  final Future<void> Function() onUpdated;

  const ProfileSettingsScreen({
    super.key,
    required this.settings,
    required this.profile,
    required this.onUpdated,
  });

  @override
  State<ProfileSettingsScreen> createState() => _ProfileSettingsScreenState();
}

class _ProfileSettingsScreenState extends State<ProfileSettingsScreen> {
  late TextEditingController _usernameCtrl;
  bool _saving = false;
  bool _uploadingAvatar = false;
  String? _avatarUrl;

  String get _myId => supabase.auth.currentUser!.id;

  @override
  void initState() {
    super.initState();
    _usernameCtrl = TextEditingController(
      text: widget.profile?['username']?.toString() ?? '',
    );
    _avatarUrl = widget.profile?['avatar_url']?.toString();
  }

  Future<void> _pickAndUploadAvatar() async {
    final s = widget.settings;
    final picker = ImagePicker();
    final file = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 512,
      maxHeight: 512,
      imageQuality: 85,
    );
    if (file == null) return;

    setState(() => _uploadingAvatar = true);
    try {
      final bytes = await file.readAsBytes();
      final ext = file.name.split('.').last.toLowerCase();
      final safeExt = (ext == 'png' || ext == 'webp') ? ext : 'jpg';
      final path =
          '$_myId/avatar_${DateTime.now().millisecondsSinceEpoch}.$safeExt';

      await supabase.storage.from('avatars').uploadBinary(
            path,
            bytes,
            fileOptions: FileOptions(
              contentType: 'image/$safeExt',
              upsert: true,
            ),
          );

      final publicUrl = supabase.storage.from('avatars').getPublicUrl(path);

      await supabase
          .from('profiles')
          .update({'avatar_url': publicUrl})
          .eq('id', _myId);

      await widget.onUpdated();
      if (mounted) {
        setState(() => _avatarUrl = publicUrl);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(s.t('Аватарка обновлена!', 'Avatar updated!')),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка загрузки фото: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _uploadingAvatar = false);
    }
  }

  Future<void> _saveUsername() async {
    final s = widget.settings;
    final clean = _usernameCtrl.text
        .trim()
        .replaceAll('@', '')
        .replaceAll(RegExp(r'\s+'), '_');
    if (clean.length < 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            s.t(
              'Никнейм должен содержать минимум 3 символа',
              'Username must be at least 3 characters',
            ),
          ),
        ),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      await supabase
          .from('profiles')
          .update({'username': clean})
          .eq('id', _myId);
      await widget.onUpdated();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(s.t('Никнейм обновлён!', 'Username updated!')),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _pickWallpaper() async {
    final picker = ImagePicker();
    final file = await picker.pickImage(source: ImageSource.gallery);
    if (file != null) {
      widget.settings.setWallpaper(file.path);
    }
  }

  Future<void> _configurePin() async {
    final s = widget.settings;
    final ctrl = TextEditingController();
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.t('Установка PIN-кода (4 цифры)', 'Set 4-digit PIN')),
        content: TextField(
          controller: ctrl,
          maxLength: 4,
          keyboardType: TextInputType.number,
          obscureText: true,
          decoration: const InputDecoration(hintText: '0000'),
        ),
        actions: [
          if (s.hasPin)
            TextButton(
              onPressed: () {
                s.setPin(null);
                Navigator.pop(ctx);
              },
              child: Text(
                s.t('Отключить PIN', 'Disable PIN'),
                style: const TextStyle(color: Colors.redAccent),
              ),
            ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(s.t('Отмена', 'Cancel')),
          ),
          ElevatedButton(
            onPressed: () {
              if (ctrl.text.length == 4) {
                s.setPin(ctrl.text);
                Navigator.pop(ctx);
              }
            },
            child: Text(s.t('Сохранить', 'Save')),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _usernameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.settings;
    final uname = _usernameCtrl.text.trim();
    return AnimatedBuilder(
      animation: s,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(
            title: Text(s.t('Настройки профиля', 'Profile Settings')),
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Center(
                child: Column(
                  children: [
                    GestureDetector(
                      onTap: _uploadingAvatar ? null : _pickAndUploadAvatar,
                      child: Stack(
                        alignment: Alignment.bottomRight,
                        children: [
                          CircleAvatar(
                            radius: 50,
                            backgroundColor: const Color(0xFF2AABEE),
                            backgroundImage: (_avatarUrl != null &&
                                    _avatarUrl!.isNotEmpty)
                                ? NetworkImage(_avatarUrl!)
                                : null,
                            child: _uploadingAvatar
                                ? const CircularProgressIndicator(
                                    color: Colors.white,
                                  )
                                : (_avatarUrl == null || _avatarUrl!.isEmpty)
                                    ? Text(
                                        uname.isNotEmpty
                                            ? uname[0].toUpperCase()
                                            : 'F',
                                        style: const TextStyle(
                                          fontSize: 36,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white,
                                        ),
                                      )
                                    : null,
                          ),
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: const BoxDecoration(
                              color: Color(0xFF2AABEE),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.camera_alt,
                              color: Colors.white,
                              size: 18,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed:
                          _uploadingAvatar ? null : _pickAndUploadAvatar,
                      icon: const Icon(Icons.photo_library_outlined, size: 18),
                      label: Text(
                        s.t('Сменить фото профиля', 'Change Profile Photo'),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _usernameCtrl,
                decoration: InputDecoration(
                  labelText: s.t('Ваш @username', 'Your @username'),
                  prefixText: '@',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              ElevatedButton(
                onPressed: _saving ? null : _saveUsername,
                child: Text(s.t('Сохранить @username', 'Save @username')),
              ),
              const Divider(height: 32),
              Text(
                s.t('Тема оформления', 'App Theme'),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('Blue (Telegram)'),
                    selected: s.themeName == 'blue',
                    onSelected: (_) => s.setTheme('blue'),
                  ),
                  ChoiceChip(
                    label: const Text('AMOLED Black'),
                    selected: s.themeName == 'amoled',
                    onSelected: (_) => s.setTheme('amoled'),
                  ),
                  ChoiceChip(
                    label: const Text('Light'),
                    selected: s.themeName == 'light',
                    onSelected: (_) => s.setTheme('light'),
                  ),
                  ChoiceChip(
                    label: const Text('Purple'),
                    selected: s.themeName == 'purple',
                    onSelected: (_) => s.setTheme('purple'),
                  ),
                ],
              ),
              const Divider(height: 32),
              ListTile(
                leading: const Icon(Icons.wallpaper),
                title: Text(s.t('Обои чата из галереи', 'Chat Wallpaper')),
                subtitle: Text(
                  s.wallpaperPath != null
                      ? s.t('Установлены', 'Custom wallpaper set')
                      : s.t('По умолчанию', 'Default'),
                ),
                trailing: s.wallpaperPath != null
                    ? IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => s.setWallpaper(null),
                      )
                    : null,
                onTap: _pickWallpaper,
              ),
              ListTile(
                leading: const Icon(Icons.lock_outline),
                title: Text(s.t('PIN-код при входе', 'App Passcode PIN')),
                subtitle: Text(
                  s.hasPin
                      ? s.t('Включён', 'Enabled')
                      : s.t('Выключен', 'Disabled'),
                ),
                onTap: _configurePin,
              ),
              ListTile(
                leading: const Icon(Icons.language),
                title: Text(s.t('Язык интерфейса', 'Language')),
                trailing: DropdownButton<String>(
                  value: s.lang,
                  items: const [
                    DropdownMenuItem(value: 'ru', child: Text('Русский')),
                    DropdownMenuItem(value: 'en', child: Text('English')),
                  ],
                  onChanged: (val) {
                    if (val != null) s.setLang(val);
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class MyGiftsScreen extends StatefulWidget {
  final AppSettings settings;
  final Future<void> Function()? onBalanceChanged;

  const MyGiftsScreen({
    super.key,
    required this.settings,
    this.onBalanceChanged,
  });

  @override
  State<MyGiftsScreen> createState() => _MyGiftsScreenState();
}

class _MyGiftsScreenState extends State<MyGiftsScreen> {
  bool _loading = true;
  List<Map<String, dynamic>> _gifts = [];

  String get _myId => supabase.auth.currentUser!.id;

  @override
  void initState() {
    super.initState();
    _loadMyGifts();
  }

  Future<void> _loadMyGifts() async {
    if (mounted) setState(() => _loading = true);
    try {
      final res = await supabase
          .from('user_gifts')
          .select()
          .eq('user_id', _myId)
          .order('created_at', ascending: false);

      final rows = List<Map<String, dynamic>>.from(res as List);
      if (rows.isEmpty) {
        if (mounted) {
          setState(() {
            _gifts = [];
            _loading = false;
          });
        }
        return;
      }

      final giftIds = rows.map((e) => e['gift_id']).toSet().toList();
      final catRes = await supabase
          .from('gifts_catalog')
          .select()
          .inFilter('id', giftIds);

      final catMap = <String, Map<String, dynamic>>{};
      for (final c in (catRes as List)) {
        catMap[c['id'].toString()] = Map<String, dynamic>.from(c);
      }

      final merged = rows.map((r) {
        final cat = catMap[r['gift_id'].toString()];
        return {
          'id': r['id'].toString(),
          'emoji': cat?['emoji'] ?? '🎁',
          'title': cat?['title'] ?? 'Gift',
          'price': (cat?['price'] as num?)?.toInt() ?? 0,
          'message_text': r['message_text'] ?? '',
          'created_at': r['created_at']?.toString() ?? '',
          'is_sold': r['is_sold'] == true,
          'is_kept': r['is_kept'] == true,
        };
      }).toList();

      if (mounted) {
        setState(() {
          _gifts = merged;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.settings;
    return Scaffold(
      appBar: AppBar(title: Text(s.t('Мои подарки', 'My Gifts'))),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _gifts.isEmpty
              ? Center(
                  child: Text(
                    s.t('У вас пока нет подарков', 'No gifts yet'),
                  ),
                )
              : GridView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _gifts.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.78,
                  ),
                  itemBuilder: (_, index) {
                    final g = _gifts[index];
                    final isSold = g['is_sold'] == true;
                    final isKept = g['is_kept'] == true;
                    final price = g['price'] as int;
                    final refund = calcGiftRefund(price);

                    return GestureDetector(
                      onTap: () async {
                        await showGiftActionSheet(
                          context: context,
                          settings: s,
                          userGiftId: g['id'].toString(),
                          emoji: g['emoji'].toString(),
                          title: g['title'].toString(),
                          price: price,
                          note: g['message_text'].toString(),
                          createdAtStr: g['created_at'].toString(),
                          isSold: isSold,
                          isKept: isKept,
                          onCompleted: () async {
                            await _loadMyGifts();
                            if (widget.onBalanceChanged != null) {
                              await widget.onBalanceChanged!();
                            }
                          },
                        );
                      },
                      child: Opacity(
                        opacity: isSold ? 0.55 : 1.0,
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Theme.of(context).cardColor,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: isSold
                                  ? Colors.grey.withOpacity(0.4)
                                  : Colors.amber.withOpacity(0.45),
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                g['emoji'].toString(),
                                style: const TextStyle(fontSize: 34),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                g['title'].toString(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                isSold
                                    ? s.t('Продан', 'Sold')
                                    : isKept
                                        ? '$price 🪙'
                                        : s.t(
                                            'Продать: $refund 🪙',
                                            'Sell: $refund 🪙',
                                          ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color:
                                      isSold ? Colors.grey : Colors.amber,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}

class BlockedUsersScreen extends StatefulWidget {
  final AppSettings settings;
  const BlockedUsersScreen({super.key, required this.settings});

  @override
  State<BlockedUsersScreen> createState() => _BlockedUsersScreenState();
}

class _BlockedUsersScreenState extends State<BlockedUsersScreen> {
  bool _loading = true;
  List<Map<String, dynamic>> _blockedProfiles = [];

  String get _myId => supabase.auth.currentUser!.id;

  @override
  void initState() {
    super.initState();
    _loadBlocked();
  }

  Future<void> _loadBlocked() async {
    try {
      final rows = await supabase
          .from('blocked_users')
          .select('blocked_id')
          .eq('blocker_id', _myId);

      final ids =
          (rows as List).map((e) => e['blocked_id'].toString()).toList();
      if (ids.isEmpty) {
        if (mounted) {
          setState(() {
            _blockedProfiles = [];
            _loading = false;
          });
        }
        return;
      }

      final profiles =
          await supabase.from('profiles').select().inFilter('id', ids);

      if (mounted) {
        setState(() {
          _blockedProfiles = List<Map<String, dynamic>>.from(profiles as List);
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _unblock(String blockedId) async {
    await supabase
        .from('blocked_users')
        .delete()
        .eq('blocker_id', _myId)
        .eq('blocked_id', blockedId);
    await _loadBlocked();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.settings;
    return Scaffold(
      appBar: AppBar(title: Text(s.t('Чёрный список', 'Blocked Users'))),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _blockedProfiles.isEmpty
              ? Center(
                  child: Text(s.t('Список пуст', 'No blocked users')),
                )
              : ListView.builder(
                  itemCount: _blockedProfiles.length,
                  itemBuilder: (_, index) {
                    final u = _blockedProfiles[index];
                    return ListTile(
                      leading: const Icon(Icons.person_off),
                      title: Text('@${u['username'] ?? 'user'}'),
                      trailing: TextButton(
                        onPressed: () => _unblock(u['id'].toString()),
                        child: Text(s.t('Разблокировать', 'Unblock')),
                      ),
                    );
                  },
                ),
    );
  }
}
