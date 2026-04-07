import 'package:app/core/theme/app_colors.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:flutter/material.dart';

class HomeOwnerLiveChatPage extends StatefulWidget {
  const HomeOwnerLiveChatPage({super.key});

  @override
  State<HomeOwnerLiveChatPage> createState() => _HomeOwnerLiveChatPageState();
}

class _HomeOwnerLiveChatPageState extends State<HomeOwnerLiveChatPage> {
  static const _designWidth = 375.0;
  static const _designHeight = 812.0;
  late final TextEditingController _messageController;
  late final ValueNotifier<bool> _hasInputNotifier;

  @override
  void initState() {
    super.initState();
    _messageController = TextEditingController();
    _hasInputNotifier = ValueNotifier<bool>(false);
    _messageController.addListener(_onMessageChanged);
  }

  void _onMessageChanged() {
    final hasInput = _messageController.text.trim().isNotEmpty;
    if (_hasInputNotifier.value != hasInput) {
      _hasInputNotifier.value = hasInput;
    }
  }

  @override
  void dispose() {
    _messageController.removeListener(_onMessageChanged);
    _messageController.dispose();
    _hasInputNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ResponsivePage(
      designWidth: _designWidth,
      designHeight: _designHeight,
      backgroundColor: const Color(0xFFF0F5F3),
      statusBarForegroundColor: Colors.black,
      builder: (context, data) {
        final routeArgs = ModalRoute.of(context)?.settings.arguments;
        var chatTitle = 'Support';
        if (routeArgs is Map) {
          final t = routeArgs['title'];
          if (t != null && t.toString().trim().isNotEmpty) {
            chatTitle = t.toString().trim();
          }
        }
        final headerIcon = chatTitle.toLowerCase().contains('support')
            ? Icons.support_agent_rounded
            : Icons.chat_bubble_rounded;

        return Column(
          children: [
            Container(
              width: double.infinity,
              padding: EdgeInsets.fromLTRB(
                data.sx(20),
                data.topOffset + data.sy(34),
                data.sx(20),
                data.sy(10),
              ),
              decoration: const BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Color(0x1F000000),
                    blurRadius: 12,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(
                      Icons.arrow_back,
                      color: Color(0xFF323232),
                    ),
                  ),
                  Container(
                    width: data.sr(40).clamp(36.0, 42.0),
                    height: data.sr(40).clamp(36.0, 42.0),
                    decoration: BoxDecoration(
                      border: Border.all(color: const Color(0xFF4A5565)),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      headerIcon,
                      color: Color(0xFF4F9672),
                      size: data.sr(20).clamp(18.0, 20.0),
                    ),
                  ),
                  SizedBox(width: data.sx(12)),
                  Expanded(
                    child: Text(
                      chatTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: const Color(0xFF4A5565),
                        fontSize: data.sp(24).clamp(18.0, 24.0),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  data.sx(20),
                  data.sy(16),
                  data.sx(20),
                  0,
                ),
                child: ListView(
                  children: [
                    Center(
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: data.sx(10),
                          vertical: data.sy(4),
                        ),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                            colors: [Color(0xFF4C8F70), Color(0xFF3A7057)],
                          ),
                          borderRadius: BorderRadius.circular(data.sr(8)),
                        ),
                        child: Text(
                          'Today',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: data.sp(12).clamp(11.0, 12.0),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: data.sy(18)),
                    _rightBubble(data, 'Hello! Jhon abraham', '09:25 AM'),
                    SizedBox(height: data.sy(26)),
                    _leftSupportBubble(
                      data,
                      'Hello ! Nazrul How are you?',
                      '09:25 AM',
                    ),
                    SizedBox(height: data.sy(14)),
                    _rightBubble(data, 'I am good', '09:25 AM'),
                    SizedBox(height: data.sy(26)),
                    _leftSupportBubble(
                      data,
                      'Have a great working week!!',
                      null,
                    ),
                    SizedBox(height: data.sy(8)),
                    Padding(
                      padding: EdgeInsets.only(left: data.sx(62)),
                      child: _leftSmallBubble(
                        data,
                        'Hope you like it',
                        '09:25 AM',
                      ),
                    ),
                    SizedBox(height: data.sy(22)),
                    _rightBubble(data, 'You did your job well!', '09:25 AM'),
                  ],
                ),
              ),
            ),
            Container(
              width: double.infinity,
              padding: EdgeInsets.fromLTRB(
                data.sx(20),
                data.sy(14),
                data.sx(20),
                data.bottomOffset + data.sy(12),
              ),
              decoration: const BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Color(0x1A224630),
                    blurRadius: 8,
                    offset: Offset(0, -3),
                  ),
                ],
              ),
              child: Container(
                height: data.sy(40).clamp(38.0, 42.0),
                padding: EdgeInsets.symmetric(horizontal: data.sx(12)),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8F8F8),
                  borderRadius: BorderRadius.circular(data.sr(24)),
                  border: Border.all(color: const Color(0xFFE6E6E6)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _messageController,
                        style: TextStyle(
                          color: const Color(0xFF646464),
                          fontSize: data.sp(11).clamp(10.0, 12.0),
                          fontWeight: FontWeight.w500,
                        ),
                        decoration: InputDecoration(
                          isDense: true,
                          border: InputBorder.none,
                          hintText: 'Write your message',
                          hintStyle: TextStyle(
                            color: const Color(0xFF797C7B),
                            fontSize: data.sp(10).clamp(10.0, 11.0),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                    ValueListenableBuilder<bool>(
                      valueListenable: _hasInputNotifier,
                      builder: (context, hasInput, _) {
                        return Icon(
                          Icons.send_outlined,
                          color: hasInput
                              ? AppColors.primaryGrStart
                              : const Color(0xFF797C7B),
                          size: data.sr(20),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _leftSupportBubble(
    ResponsivePageData data,
    String text,
    String? time,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: data.sr(40),
          height: data.sr(40),
          decoration: BoxDecoration(
            border: Border.all(color: const Color(0xFF4C8F70)),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.support_agent_rounded,
            color: Color(0xFF4F9672),
          ),
        ),
        SizedBox(width: data.sx(10)),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Support',
                style: TextStyle(
                  color: const Color(0xFF646464),
                  fontSize: data.sp(14).clamp(13.0, 14.0),
                  fontWeight: FontWeight.w500,
                ),
              ),
              SizedBox(height: data.sy(6)),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: data.sx(12),
                  vertical: data.sy(10),
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: AppColors.primaryGrStart),
                  borderRadius: BorderRadius.only(
                    topRight: Radius.circular(data.sr(20)),
                    bottomLeft: Radius.circular(data.sr(20)),
                    bottomRight: Radius.circular(data.sr(20)),
                  ),
                ),
                child: Text(
                  text,
                  style: TextStyle(
                    color: const Color(0xFF646464),
                    fontSize: data.sp(12).clamp(11.0, 12.0),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              if (time != null) ...[
                SizedBox(height: data.sy(6)),
                Padding(
                  padding: EdgeInsets.only(left: data.sx(90)),
                  child: Text(
                    time,
                    style: TextStyle(
                      color: const Color(0xFF797C7B),
                      fontSize: data.sp(10).clamp(9.0, 10.0),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _leftSmallBubble(ResponsivePageData data, String text, String time) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: data.sx(12),
            vertical: data.sy(10),
          ),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: AppColors.primaryGrStart),
            borderRadius: BorderRadius.only(
              topRight: Radius.circular(data.sr(20)),
              bottomLeft: Radius.circular(data.sr(20)),
              bottomRight: Radius.circular(data.sr(20)),
            ),
          ),
          child: Text(
            text,
            style: TextStyle(
              color: const Color(0xFF646464),
              fontSize: data.sp(12).clamp(11.0, 12.0),
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        SizedBox(height: data.sy(6)),
        Padding(
          padding: EdgeInsets.only(left: data.sx(70)),
          child: Text(
            time,
            style: TextStyle(
              color: const Color(0xFF797C7B),
              fontSize: data.sp(10).clamp(9.0, 10.0),
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  Widget _rightBubble(ResponsivePageData data, String text, String time) {
    return Align(
      alignment: Alignment.centerRight,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: data.sx(12),
              vertical: data.sy(10),
            ),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(data.sr(20)),
                bottomLeft: Radius.circular(data.sr(20)),
                bottomRight: Radius.circular(data.sr(20)),
              ),
            ),
            child: Text(
              text,
              style: TextStyle(
                color: const Color(0xFF646464),
                fontSize: data.sp(12).clamp(11.0, 12.0),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          SizedBox(height: data.sy(6)),
          Text(
            time,
            style: TextStyle(
              color: const Color(0xFF797C7B),
              fontSize: data.sp(10).clamp(9.0, 10.0),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
