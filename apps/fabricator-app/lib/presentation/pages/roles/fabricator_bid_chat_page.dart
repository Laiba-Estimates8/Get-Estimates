import 'package:app/core/theme/app_colors.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:flutter/material.dart';

class FabricatorBidChatPage extends StatefulWidget {
  const FabricatorBidChatPage({super.key});

  @override
  State<FabricatorBidChatPage> createState() => _FabricatorBidChatPageState();
}

class _FabricatorBidChatPageState extends State<FabricatorBidChatPage> {
  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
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
        return Column(
          children: [
            _buildHeader(context, data),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  data.sx(20),
                  data.sy(20),
                  data.sx(20),
                  data.sy(10),
                ),
                children: [
                  Center(
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: data.sx(8),
                        vertical: data.sy(5),
                      ),
                      decoration: BoxDecoration(
                        gradient: AppColors.primaryGrGradient,
                        borderRadius: BorderRadius.circular(data.sr(6)),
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
                  SizedBox(height: data.sy(24)),
                  _rightBubble(data, 'Hello! Jhon abraham', '09:25 AM'),
                  SizedBox(height: data.sy(20)),
                  _leftBubble(
                    data,
                    message: 'Hello ! Nazrul How are you?',
                    showAvatar: true,
                    showName: true,
                  ),
                  SizedBox(height: data.sy(20)),
                  _rightBubble(data, 'I am good', '09:25 AM'),
                  SizedBox(height: data.sy(20)),
                  _leftBubble(
                    data,
                    message: 'Have a great working week!!',
                    showAvatar: true,
                    showName: true,
                  ),
                  SizedBox(height: data.sy(10)),
                  Padding(
                    padding: EdgeInsets.only(left: data.sx(82)),
                    child: _leftBubble(
                      data,
                      message: 'Hope you like it',
                      showAvatar: false,
                      showName: false,
                    ),
                  ),
                  SizedBox(height: data.sy(20)),
                  _rightBubble(data, 'You did your job well!', '09:25 AM'),
                ],
              ),
            ),
            _buildComposer(data),
          ],
        );
      },
    );
  }

  Widget _buildHeader(BuildContext context, ResponsivePageData data) {
    return Container(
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
          InkWell(
            onTap: () => Navigator.of(context).maybePop(),
            borderRadius: BorderRadius.circular(data.sr(12)),
            child: SizedBox(
              width: data.sr(20),
              height: data.sr(20),
              child: Icon(
                Icons.arrow_back_rounded,
                size: data.sr(20),
                color: const Color(0xFF323232),
              ),
            ),
          ),
          SizedBox(width: data.sx(12)),
          Container(
            width: data.sr(44),
            height: data.sr(44),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFF4A5565)),
            ),
            child: Icon(
              Icons.support_agent_rounded,
              color: AppColors.primaryGrStart,
              size: data.sr(24),
            ),
          ),
          SizedBox(width: data.sx(12)),
          Text(
            'Ali Hassan',
            style: TextStyle(
              color: const Color(0xFF4A5565),
              fontSize: data.sp(16).clamp(15.0, 16.0),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _leftBubble(
    ResponsivePageData data, {
    required String message,
    required bool showAvatar,
    required bool showName,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showAvatar)
          Container(
            width: data.sr(40),
            height: data.sr(40),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.primaryGrStart),
            ),
            child: Icon(
              Icons.support_agent_rounded,
              size: data.sr(22),
              color: AppColors.primaryGrStart,
            ),
          ),
        if (showAvatar) SizedBox(width: data.sx(10)),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (showName)
              Text(
                'Ali Hassan',
                style: TextStyle(
                  color: const Color(0xFF646464),
                  fontSize: data.sp(14).clamp(13.0, 14.0),
                  fontWeight: FontWeight.w500,
                ),
              ),
            if (showName) SizedBox(height: data.sy(8)),
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: data.sx(12),
                vertical: data.sy(9),
              ),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topRight: Radius.circular(data.sr(20)),
                  bottomLeft: Radius.circular(data.sr(20)),
                  bottomRight: Radius.circular(data.sr(20)),
                ),
              ),
              child: Text(
                message,
                style: TextStyle(
                  color: const Color(0xFF646464),
                  fontSize: data.sp(12).clamp(11.0, 12.0),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            SizedBox(height: data.sy(8)),
            Padding(
              padding: EdgeInsets.only(left: data.sx(104)),
              child: Text(
                '09:25 AM',
                style: TextStyle(
                  color: const Color(0xFF797C7B),
                  fontSize: data.sp(10).clamp(9.0, 10.0),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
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
              vertical: data.sy(9),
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
                fontSize: data.sp(14).clamp(13.0, 14.0),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          SizedBox(height: data.sy(8)),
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

  Widget _buildComposer(ResponsivePageData data) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        data.sx(20),
        data.sy(15),
        data.sx(20),
        data.bottomOffset + data.sy(12),
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Color(0x1A224630),
            blurRadius: 7.7,
            offset: Offset(0, -3),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(
            Icons.add_box_outlined,
            color: const Color(0xFF667085),
            size: data.sr(26),
          ),
          SizedBox(width: data.sx(10)),
          Expanded(
            child: Container(
              height: data.sy(40).clamp(38.0, 42.0),
              padding: EdgeInsets.symmetric(horizontal: data.sx(12)),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(data.sr(24)),
                border: Border.all(color: const Color(0xFFE6E6E6)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      onChanged: (_) => setState(() {}),
                      style: TextStyle(
                        color: const Color(0xFF646464),
                        fontSize: data.sp(12).clamp(11.0, 12.0),
                        fontWeight: FontWeight.w500,
                      ),
                      decoration: InputDecoration(
                        border: InputBorder.none,
                        isDense: true,
                        hintText: 'Write your message',
                        hintStyle: TextStyle(
                          color: const Color(0xFF797C7B),
                          fontSize: data.sp(12).clamp(11.0, 12.0),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                  Icon(
                    Icons.send_outlined,
                    size: data.sr(20),
                    color: _controller.text.trim().isNotEmpty
                        ? AppColors.primaryGrStart
                        : const Color(0xFF797C7B),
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
