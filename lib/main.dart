import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Supabase settings come from --dart-define-from-file=config/supabase.json.
  const url = String.fromEnvironment('SUPABASE_URL');
  const key = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
  String? startupError;
  if (url.isEmpty || key.isEmpty) {
    startupError = 'Supabase configuration is missing. See README.md.';
  } else {
    try {
      await Supabase.initialize(url: url, publishableKey: key);
    } catch (_) {
      startupError = 'Could not start. Please restart the application.';
    }
  }
  runApp(CommentApp(startupError: startupError));
}

class CommentApp extends StatelessWidget {
  const CommentApp({super.key, this.startupError});
  final String? startupError;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'They Chat',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF167D7F)),
        scaffoldBackgroundColor: const Color(0xFFF4F7F8),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: Color(0xFF1C3038),
          surfaceTintColor: Colors.transparent,
          elevation: 0,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 16,
          ),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(18)),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: const BorderSide(color: Color(0xFFDDE5E7)),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF167D7F),
            foregroundColor: Colors.white,
            disabledBackgroundColor: const Color(0xFFB7CDCE),
            elevation: 0,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
          ),
        ),
      ),
      home: startupError == null
          ? const NamePage()
          : Scaffold(
              body: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(startupError!),
                ),
              ),
            ),
    );
  }
}

class NamePage extends StatefulWidget {
  const NamePage({super.key});
  @override
  State<NamePage> createState() => _NamePageState();
}

class _NamePageState extends State<NamePage> {
  final TextEditingController _controller = TextEditingController();
  bool _joining = false;
  String? _error;

  Future<void> _joinChat() async {
    if (_joining) return;
    final name = _controller.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Please enter your name.');
      return;
    }
    setState(() {
      _joining = true;
      _error = null;
    });
    try {
      final client = Supabase.instance.client;
      // Reuse a saved session; no email or password is needed.
      if (client.auth.currentSession == null) {
        await client.auth.signInAnonymously();
      }
      if (!mounted) return;
      await Navigator.of(context).push<void>(
        MaterialPageRoute(builder: (_) => CommentPage(senderName: name)),
      );
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Could not join. Check your connection and retry.',
        );
      }
    } finally {
      if (mounted) setState(() => _joining = false);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE0F1EF),
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: const Icon(
                        Icons.forum_rounded,
                        size: 36,
                        color: Color(0xFF167D7F),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'They Chat',
                    style: TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1C3038),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'A simple place to talk.',
                    style: TextStyle(fontSize: 17, color: Color(0xFF60747D)),
                  ),
                  const SizedBox(height: 36),
                  const Text(
                    'Choose a name to join the shared conversation.',
                    style: TextStyle(color: Color(0xFF60747D), height: 1.5),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _controller,
                    enabled: !_joining,
                    maxLength: 30,
                    decoration: const InputDecoration(
                      labelText: 'Your name',
                      prefixIcon: Icon(Icons.person_outline_rounded),
                    ),
                    textInputAction: TextInputAction.go,
                    onSubmitted: (_) => _joinChat(),
                  ),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        _error!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  const SizedBox(height: 8),
                  ElevatedButton.icon(
                    onPressed: _joining ? null : _joinChat,
                    icon: const Icon(Icons.arrow_forward_rounded, size: 20),
                    label: Text(_joining ? 'Joining...' : 'Join'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class CommentPage extends StatefulWidget {
  const CommentPage({super.key, required this.senderName});
  final String senderName;
  @override
  State<CommentPage> createState() => _CommentPageState();
}

class _CommentPageState extends State<CommentPage> {
  final TextEditingController _controller = TextEditingController();
  final SupabaseClient _client = Supabase.instance.client;
  late Stream<List<Map<String, dynamic>>> _messages;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _messages = _watchMessages();
  }

  Stream<List<Map<String, dynamic>>> _watchMessages() {
    // Store this stream in State so rebuilds do not create new subscriptions.
    // Identity IDs give a stable server-assigned order. reverse:true puts new messages below.
    return _client
        .from('messages')
        .stream(primaryKey: ['id'])
        .order('id', ascending: false);
  }

  Future<void> _sendMessage() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      final user = _client.auth.currentUser;
      if (user == null) throw StateError('No active session');
      await _client.from('messages').insert({
        'text': text,
        'sender_name': widget.senderName,
        'sender_id': user.id,
      });
      if (mounted) _controller.clear();
      // Realtime updates the list; no local message insertion is needed.
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Message could not be sent. Please try again.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 76,
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'They Chat',
              style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              'Shared conversation · ${widget.senderName}',
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, color: Color(0xFF60747D)),
            ),
          ],
        ),
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: Column(
              children: [
                Expanded(
                  child: StreamBuilder<List<Map<String, dynamic>>>(
                    stream: _messages,
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text('Messages could not be loaded.'),
                              TextButton(
                                onPressed: () => setState(
                                  () => _messages = _watchMessages(),
                                ),
                                child: const Text('Retry'),
                              ),
                            ],
                          ),
                        );
                      }
                      if (!snapshot.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      final messages = snapshot.data!;
                      if (messages.isEmpty) {
                        return const Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.chat_bubble_outline_rounded,
                                size: 40,
                                color: Color(0xFF90AAA9),
                              ),
                              SizedBox(height: 12),
                              Text(
                                'Say the first hello.',
                                style: TextStyle(color: Color(0xFF60747D)),
                              ),
                            ],
                          ),
                        );
                      }
                      return ListView.builder(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 20,
                        ),
                        reverse: true,
                        itemCount: messages.length,
                        itemBuilder: (context, index) {
                          final message = messages[index];
                          return MessageBubble(
                            key: ValueKey(message['id']),
                            text: message['text'] as String,
                            senderName: message['sender_name'] as String,
                            createdAt: message['created_at'] as String,
                            isMine:
                                message['sender_id'] ==
                                _client.auth.currentUser?.id,
                          );
                        },
                      );
                    },
                  ),
                ),
                Container(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(top: BorderSide(color: Color(0xFFE5ECEE))),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _controller,
                          enabled: !_sending,
                          maxLength: 1000,
                          minLines: 1,
                          maxLines: 4,
                          textInputAction: TextInputAction.send,
                          decoration: const InputDecoration(
                            hintText: 'Write a message...',
                            counterText: '',
                            fillColor: Color(0xFFF4F7F8),
                          ),
                          onSubmitted: (_) => _sendMessage(),
                        ),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton.icon(
                        onPressed: _sending ? null : _sendMessage,
                        icon: const Icon(Icons.send_rounded, size: 18),
                        label: Text(_sending ? 'Sending...' : 'Send'),
                      ),
                    ],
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

// One small widget keeps the message layout separate from sending and listening.
class MessageBubble extends StatelessWidget {
  const MessageBubble({
    super.key,
    required this.text,
    required this.senderName,
    required this.createdAt,
    required this.isMine,
  });

  final String text;
  final String senderName;
  final String createdAt;
  final bool isMine;

  @override
  Widget build(BuildContext context) {
    // The database timestamp is UTC; display it in the device's local time.
    final date = DateTime.tryParse(createdAt)?.toLocal();
    final time = date == null
        ? ''
        : '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width.clamp(0, 800) * 0.78,
        ),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
        decoration: BoxDecoration(
          color: isMine ? const Color(0xFFDDF0EC) : Colors.white,
          border: Border.all(
            color: isMine ? const Color(0xFFCBE5DF) : const Color(0xFFE3EAED),
          ),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(isMine ? 18 : 4),
            bottomRight: Radius.circular(isMine ? 4 : 18),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              senderName,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Color(0xFF167D7F),
              ),
            ),
            const SizedBox(height: 5),
            Text(
              text,
              style: const TextStyle(
                fontSize: 15,
                height: 1.4,
                color: Color(0xFF1C3038),
              ),
            ),
            const SizedBox(height: 5),
            Text(
              time,
              style: const TextStyle(fontSize: 10, color: Color(0xFF60747D)),
            ),
          ],
        ),
      ),
    );
  }
}
