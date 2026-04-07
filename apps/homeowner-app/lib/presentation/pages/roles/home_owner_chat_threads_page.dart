import 'package:app/app/router/app_router.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:flutter/material.dart';

/// Lists conversation threads; opening a row navigates to the live chat screen.
class HomeOwnerChatThreadsPage extends StatelessWidget {
  const HomeOwnerChatThreadsPage({super.key});

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  static const _threads = <_ThreadItem>[
    _ThreadItem(
      id: 'support',
      title: 'Support',
      preview: 'Hello! How can we help you today?',
      timeLabel: 'Now',
      icon: Icons.support_agent_rounded,
    ),
    _ThreadItem(
      id: 'fabricator-bid',
      title: 'Fabricator — Quote',
      preview: 'We reviewed your Main Gate estimate…',
      timeLabel: 'Yesterday',
      icon: Icons.handyman_outlined,
    ),
    _ThreadItem(
      id: 'project-updates',
      title: 'Project updates',
      preview: 'Your marketplace post has new activity.',
      timeLabel: 'Mon',
      icon: Icons.folder_open_rounded,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return ResponsivePage(
      designWidth: _designWidth,
      designHeight: _designHeight,
      backgroundColor: const Color(0xFFF0F5F3),
      statusBarForegroundColor: Colors.black,
      builder: (context, data) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                data.sx(12),
                data.topOffset + data.sy(8),
                data.sx(12),
                data.sy(12),
              ),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: Icon(
                      Icons.arrow_back_ios_new_rounded,
                      size: data.sr(20),
                      color: const Color(0xFF1F1F39),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      'Messages',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: data.sp(18).clamp(16.0, 18.0),
                        color: const Color(0xFF101010),
                      ),
                    ),
                  ),
                  SizedBox(width: data.sx(40)),
                ],
              ),
            ),
            Expanded(
              child: ListView.separated(
                padding: EdgeInsets.fromLTRB(
                  data.sx(16),
                  data.sy(4),
                  data.sx(16),
                  data.bottomOffset + data.sy(24),
                ),
                itemCount: _threads.length,
                separatorBuilder: (context, index) =>
                    SizedBox(height: data.sy(10).clamp(8.0, 12.0)),
                itemBuilder: (context, index) {
                  final thread = _threads[index];
                  return Material(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(data.sr(14)),
                    child: InkWell(
                      onTap: () {
                        Navigator.of(context).pushNamed(
                          AppRouter.homeOwnerLiveChat,
                          arguments: {
                            'title': thread.title,
                            'threadId': thread.id,
                          },
                        );
                      },
                      borderRadius: BorderRadius.circular(data.sr(14)),
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: data.sx(14),
                          vertical: data.sy(14).clamp(12.0, 16.0),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: data.sr(48).clamp(44.0, 52.0),
                              height: data.sr(48).clamp(44.0, 52.0),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF0F5F3),
                                borderRadius:
                                    BorderRadius.circular(data.sr(12)),
                              ),
                              child: Icon(
                                thread.icon,
                                color: AppColors.primaryGrStart,
                                size: data.sr(24),
                              ),
                            ),
                            SizedBox(width: data.sx(12)),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          thread.title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontWeight: FontWeight.w600,
                                            fontSize:
                                                data.sp(14).clamp(13.0, 14.0),
                                            color: const Color(0xFF1F2937),
                                          ),
                                        ),
                                      ),
                                      Text(
                                        thread.timeLabel,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w400,
                                          fontSize:
                                              data.sp(11).clamp(10.0, 11.0),
                                          color: const Color(0xFF9CA3AF),
                                        ),
                                      ),
                                    ],
                                  ),
                                  SizedBox(height: data.sy(4)),
                                  Text(
                                    thread.preview,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w400,
                                      fontSize:
                                          data.sp(12).clamp(11.0, 12.0),
                                      height: 1.35,
                                      color: const Color(0xFF6B7280),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ThreadItem {
  const _ThreadItem({
    required this.id,
    required this.title,
    required this.preview,
    required this.timeLabel,
    required this.icon,
  });

  final String id;
  final String title;
  final String preview;
  final String timeLabel;
  final IconData icon;
}
