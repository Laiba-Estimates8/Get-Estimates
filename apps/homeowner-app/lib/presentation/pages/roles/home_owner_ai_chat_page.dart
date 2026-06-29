import 'package:app/core/services/home_owner_ai_chat_client.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/presentation/widgets/home_owner_back_title_header_row.dart';
import 'package:app/presentation/widgets/home_owner_bottom_nav.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:flutter/material.dart';

class HomeOwnerAiChatPage extends StatefulWidget {
  const HomeOwnerAiChatPage({super.key});

  @override
  State<HomeOwnerAiChatPage> createState() => _HomeOwnerAiChatPageState();
}

class _HomeOwnerAiChatPageState extends State<HomeOwnerAiChatPage> {
  static const _designWidth = 375.0;
  static const _designHeight = 812.0;
  static const _welcomeMessage =
      "Hi! I'm Get Estimates Assistant. Ask me about inspiration ideas, categories, estimates, materials, delivery, or how to use the app.";
  static const _suggestions = <String>[
    'How do estimates work?',
    'Show me wardrobe ideas',
    'Which categories do you support?',
    'Delivery and returns info',
  ];

  final _client = HomeOwnerAiChatClient();
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  final List<HomeOwnerAiChatMessage> _messages = [
    HomeOwnerAiChatMessage(role: 'assistant', content: _welcomeMessage),
  ];

  bool _loading = false;
  String _error = '';

  @override
  void dispose() {
    _client.close();
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _submitMessage([String? seeded]) async {
    final text = (seeded ?? _controller.text).trim();
    if (text.isEmpty || _loading) return;

    setState(() {
      _error = '';
      _messages.add(HomeOwnerAiChatMessage(role: 'user', content: text));
      _loading = true;
      if (seeded == null) {
        _controller.clear();
      }
    });
    _scrollToBottom();

    try {
      final history = _messages.where((m) => m.content != _welcomeMessage).toList();
      final reply = await _client.sendMessage(
        history: history,
        userMessage: text,
      );
      if (!mounted) return;
      setState(() {
        _messages.add(HomeOwnerAiChatMessage(role: 'assistant', content: reply));
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Bad state: ', '');
        _messages.add(
          const HomeOwnerAiChatMessage(
            role: 'assistant',
            content:
                'Sorry, I am having trouble replying right now. Please try again in a moment.',
          ),
        );
      });
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
        _scrollToBottom();
      }
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ResponsivePage(
      designWidth: _designWidth,
      designHeight: _designHeight,
      backgroundColor: isDark ? AppColors.darkBackground : const Color(0xFFF0F5F3),
      statusBarForegroundColor: isDark ? Colors.white : Colors.black,
      resizeToAvoidBottomInset: true,
      builder: (context, data) {
        final bottomInset = data.keyboardBottomInset > 0.5
            ? data.sy(10)
            : data.homeOwnerShellNavOverlayHeight(context) + data.sy(10);
        return Stack(
          fit: StackFit.expand,
          children: [
            Column(
              children: [
                SizedBox(height: data.sy(54)),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: data.sx(16)),
                  child: HomeOwnerBackTitleHeaderRow(
                    data: data,
                    title: 'AI Assistant',
                    foregroundColor: isDark ? AppColors.darkText : Colors.black,
                    onBack: () => Navigator.of(context).maybePop(),
                  ),
                ),
                SizedBox(height: data.sy(10)),
                Expanded(
                  child: ListView(
                    controller: _scrollController,
                    padding: EdgeInsets.fromLTRB(
                      data.sx(16),
                      data.sy(8),
                      data.sx(16),
                      data.sy(16),
                    ),
                    children: [
                      Container(
                        padding: EdgeInsets.all(data.sr(16)),
                        decoration: BoxDecoration(
                          color: isDark ? AppColors.darkSurface : Colors.white,
                          borderRadius: BorderRadius.circular(data.sr(18)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Get Estimates Assistant',
                              style: TextStyle(
                                color: isDark ? AppColors.darkText : const Color(0xFF111827),
                                fontWeight: FontWeight.w700,
                                fontSize: data.sp(18).clamp(16.0, 18.0),
                              ),
                            ),
                            SizedBox(height: data.sy(6)),
                            Text(
                              'Furniture, interiors, inspiration gallery, estimates, pricing, delivery, and app help.',
                              style: TextStyle(
                                color: isDark ? AppColors.darkMutedText : const Color(0xFF6B7280),
                                fontSize: data.sp(13).clamp(12.0, 13.0),
                                height: 1.45,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: data.sy(12)),
                      ..._messages.map((message) {
                        final isUser = message.role == 'user';
                        return Padding(
                          padding: EdgeInsets.only(bottom: data.sy(10)),
                          child: Align(
                            alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                            child: Container(
                              constraints: BoxConstraints(maxWidth: data.width * 0.78),
                              padding: EdgeInsets.symmetric(
                                horizontal: data.sx(14),
                                vertical: data.sy(11),
                              ),
                              decoration: BoxDecoration(
                                color: isUser
                                    ? AppColors.primaryGrStart
                                    : (isDark ? AppColors.darkSurface : Colors.white),
                                borderRadius: BorderRadius.circular(data.sr(18)),
                              ),
                              child: Text(
                                message.content,
                                style: TextStyle(
                                  color: isUser
                                      ? Colors.white
                                      : (isDark ? AppColors.darkText : const Color(0xFF111827)),
                                  fontSize: data.sp(14).clamp(13.0, 14.0),
                                  height: 1.45,
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                      if (_loading)
                        Padding(
                          padding: EdgeInsets.only(bottom: data.sy(10)),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: data.sx(14),
                                vertical: data.sy(11),
                              ),
                              decoration: BoxDecoration(
                                color: isDark ? AppColors.darkSurface : Colors.white,
                                borderRadius: BorderRadius.circular(data.sr(18)),
                              ),
                              child: Text(
                                'Typing…',
                                style: TextStyle(
                                  color: isDark ? AppColors.darkMutedText : const Color(0xFF6B7280),
                                  fontSize: data.sp(14).clamp(13.0, 14.0),
                                ),
                              ),
                            ),
                          ),
                        ),
                      if (_messages.length == 1 && !_loading)
                        Wrap(
                          spacing: data.sx(8),
                          runSpacing: data.sy(8),
                          children: [
                            for (final suggestion in _suggestions)
                              InkWell(
                                onTap: () => _submitMessage(suggestion),
                                borderRadius: BorderRadius.circular(data.sr(18)),
                                child: Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: data.sx(12),
                                    vertical: data.sy(8),
                                  ),
                                  decoration: BoxDecoration(
                                    color: isDark ? AppColors.darkSurface : Colors.white,
                                    borderRadius: BorderRadius.circular(data.sr(18)),
                                  ),
                                  child: Text(
                                    suggestion,
                                    style: TextStyle(
                                      color: isDark ? AppColors.darkText : const Color(0xFF111827),
                                      fontSize: data.sp(13).clamp(12.0, 13.0),
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      if (_error.isNotEmpty)
                        Padding(
                          padding: EdgeInsets.only(top: data.sy(8)),
                          child: Text(
                            _error,
                            style: TextStyle(
                              color: const Color(0xFFB42318),
                              fontSize: data.sp(12).clamp(11.0, 12.0),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      data.sx(16),
                      data.sy(8),
                      data.sx(16),
                      bottomInset + data.sy(10),
                    ),
                    child: Container(
                      padding: EdgeInsets.fromLTRB(
                        data.sx(12),
                        data.sy(8),
                        data.sx(8),
                        data.sy(8),
                      ),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.darkSurface : Colors.white,
                        borderRadius: BorderRadius.circular(data.sr(20)),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _controller,
                              minLines: 1,
                              maxLines: 4,
                              textInputAction: TextInputAction.send,
                              onSubmitted: (_) => _submitMessage(),
                              decoration: InputDecoration(
                                border: InputBorder.none,
                                isDense: true,
                                hintText: 'Ask about estimates, products, delivery…',
                                hintStyle: TextStyle(
                                  color: isDark ? AppColors.darkMutedText : const Color(0xFF9CA3AF),
                                  fontSize: data.sp(14).clamp(13.0, 14.0),
                                ),
                              ),
                              style: TextStyle(
                                color: isDark ? AppColors.darkText : const Color(0xFF111827),
                                fontSize: data.sp(14).clamp(13.0, 14.0),
                              ),
                            ),
                          ),
                          SizedBox(width: data.sx(8)),
                          InkWell(
                            onTap: _loading ? null : _submitMessage,
                            borderRadius: BorderRadius.circular(data.sr(18)),
                            child: Container(
                              width: data.sr(38).clamp(36.0, 40.0),
                              height: data.sr(38).clamp(36.0, 40.0),
                              decoration: BoxDecoration(
                                gradient: _loading ? null : AppColors.primaryGrGradient,
                                color: _loading
                                    ? (isDark ? AppColors.darkSurfaceElevated : const Color(0xFFE5E7EB))
                                    : null,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.send_rounded,
                                color: _loading
                                    ? (isDark ? AppColors.darkMutedText : const Color(0xFF9CA3AF))
                                    : Colors.white,
                                size: data.sr(18),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: HomeOwnerBottomNav(
                data: data,
                activeTab: HomeOwnerNavTab.profile,
                useViewPaddingBottomInset: true,
                onTabSelected: (i) =>
                    HomeOwnerBottomNav.navigateToDashboardTab(context, i),
              ),
            ),
          ],
        );
      },
    );
  }
}
