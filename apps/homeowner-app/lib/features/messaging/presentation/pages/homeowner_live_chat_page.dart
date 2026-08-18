import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:app/app/router/app_router.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/auth/application/use_cases/homeowner_auth_session_use_case.dart';
import 'package:app/features/ai_chat/data/services/home_owner_ai_chat_client.dart';
import 'package:app/features/messaging/data/repositories/homeowner_messaging_center.dart';
import 'package:app/features/messaging/data/repositories/homeowner_support_chat_repository.dart';
import 'package:app/features/messaging/data/support/bid_chat_image_encode.dart';
import 'package:app/shared/widgets/app_message_popup.dart';
import 'package:app/shared/widgets/firestore_image.dart';
import 'package:app/shared/presentation/responsive_page.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'dart:io';

/// Support chat backed by [support_threads] / [homeownerEnsureSupportThread].
class HomeOwnerLiveChatPage extends StatefulWidget {
  const HomeOwnerLiveChatPage({super.key});

  @override
  State<HomeOwnerLiveChatPage> createState() => _HomeOwnerLiveChatPageState();
}

class _HomeOwnerLiveChatPageState extends State<HomeOwnerLiveChatPage> {
  static const _designWidth = 375.0;
  static const _designHeight = 812.0;
  static const _starterPrompts = <String>[
    'Estimate a main gate 12 x 8',
    'Show me sofa designs',
    'What ceiling design ideas do you have?',
    'Check price for my inspiration design',
  ];

  late final TextEditingController _messageController;
  late final ValueNotifier<bool> _hasInputNotifier;
  final HomeOwnerAiChatClient _aiClient = HomeOwnerAiChatClient();
  final HomeownerSupportChatRepository _supportChatRepository =
      HomeownerSupportChatRepository();
  final AudioRecorder _audioRecorder = AudioRecorder();
  final AudioPlayer _audioPlayer = AudioPlayer();
  final stt.SpeechToText _speechToText = stt.SpeechToText();

  StreamSubscription<List<HomeownerSupportChatMessage>>? _messagesSub;
  List<HomeownerSupportChatMessage> _messages = [];
  bool _primed = false;
  bool _awaitingAiReply = false;
  bool _sendingPhoto = false;
  bool _recordingAudio = false;
  bool _speechListening = false;
  bool _audioPressActive = false;
  bool _audioStopRequested = false;
  String _voiceTranscript = '';
  String? _playingAudioMessageId;

  String _threadId = '';
  String _chatTitle = 'Support';

  @override
  void initState() {
    super.initState();
    _messageController = TextEditingController();
    _hasInputNotifier = ValueNotifier<bool>(false);
    _messageController.addListener(_onMessageChanged);
    _audioPlayer.setReleaseMode(ReleaseMode.stop);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_threadId.isNotEmpty) return;
    final routeArgs = ModalRoute.of(context)?.settings.arguments;
    var mode = 'support';
    if (routeArgs is Map) {
      final m = routeArgs['mode']?.toString().trim();
      if (m != null && m.isNotEmpty) mode = m;
      final t = routeArgs['title']?.toString().trim();
      if (t != null && t.isNotEmpty) _chatTitle = t;
    }
    if (mode != 'support') {
      _chatTitle = 'Support';
    }
    final uid = HomeownerAuthSessionUseCase.instance.authenticatedUser?.uid;
    if (uid == null || uid.isEmpty) return;
    _threadId = homeownerSupportThreadDocId(uid);
    unawaited(homeownerEnsureSupportThread(uid));
    _attachMessagesListener();
  }

  void _attachMessagesListener() {
    if (_threadId.isEmpty) return;
    _messagesSub = _supportChatRepository.watchMessages(_threadId).listen((
      messages,
    ) {
      final currentUid =
          HomeownerAuthSessionUseCase.instance.authenticatedUser?.uid ?? '';
      final hasFreshAssistantReply =
          messages.isNotEmpty && messages.last.senderId != currentUid;
      if (!_primed) {
        _primed = true;
        setState(() {
          _messages = messages;
          if (hasFreshAssistantReply) _awaitingAiReply = false;
        });
        _scrollToBottom();
        return;
      }
      setState(() {
        _messages = messages;
        if (hasFreshAssistantReply) _awaitingAiReply = false;
      });
      _scrollToBottom();
    });
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // ListView scroll handled in build if we add controller - skip for short support chats
    });
  }

  void _onMessageChanged() {
    final hasInput = _messageController.text.trim().isNotEmpty;
    if (_hasInputNotifier.value != hasInput) {
      _hasInputNotifier.value = hasInput;
    }
  }

  @override
  void dispose() {
    _messagesSub?.cancel();
    _messageController.removeListener(_onMessageChanged);
    _messageController.dispose();
    _hasInputNotifier.dispose();
    unawaited(_speechToText.cancel());
    _audioRecorder.dispose();
    _audioPlayer.dispose();
    _aiClient.close();
    super.dispose();
  }

  List<HomeOwnerAiChatMessage> _historyForAi(String uid) {
    return _messages
        .map((message) {
          if (message.messageType == kBidChatMessageTypeImage ||
              message.messageType == 'audio') {
            return null;
          }
          final senderId = message.senderId;
          final text = message.text.trim();
          if (text.isEmpty) return null;
          final role = senderId == uid ? 'user' : 'assistant';
          return HomeOwnerAiChatMessage(role: role, content: text);
        })
        .whereType<HomeOwnerAiChatMessage>()
        .toList();
  }

  Future<void> _beginAudioRecording() async {
    _audioStopRequested = false;
    final uid = HomeownerAuthSessionUseCase.instance.authenticatedUser?.uid;
    if (uid == null || uid.isEmpty || _threadId.isEmpty) return;
    final hasPermission = await _audioRecorder.hasPermission();
    if (!hasPermission) {
      if (!mounted) return;
      await AppMessagePopup.show(
        context,
        message: 'Microphone permission is required to send voice messages.',
        isError: true,
      );
      return;
    }
    _voiceTranscript = '';
    final speechAvailable = await _speechToText.initialize();
    if (speechAvailable) {
      _speechListening = true;
      if (mounted) {
        setState(() => _recordingAudio = true);
      }
      await _speechToText.listen(
        onResult: (result) {
          _voiceTranscript = result.recognizedWords;
          if (mounted) setState(() {});
        },
      );
      if (!_audioPressActive) {
        await _stopAndSendAudio();
      }
      return;
    }

    await _startAudioFileRecording();
  }

  Future<void> _startAudioFileRecording() async {
    final dir = await getTemporaryDirectory();
    final filePath = '${dir.path}/voice_${DateTime.now().millisecondsSinceEpoch}.m4a';
    await _audioRecorder.start(
      const RecordConfig(encoder: AudioEncoder.aacLc, bitRate: 128000, sampleRate: 44100),
      path: filePath,
    );
    if (mounted) {
      setState(() => _recordingAudio = true);
    }
    if (!_audioPressActive) {
      await _stopAndSendAudio();
    }
  }

  void _onAudioPressDown() {
    if (_recordingAudio || _audioPressActive) return;
    _audioPressActive = true;
    unawaited(_beginAudioRecording());
  }

  void _onAudioPressUp() {
    _audioPressActive = false;
    if (_recordingAudio) {
      unawaited(_stopAndSendAudio());
    } else {
      _audioStopRequested = true;
    }
  }

  Future<void> _stopAndSendAudio() async {
    final uid = HomeownerAuthSessionUseCase.instance.authenticatedUser?.uid;
    if (uid == null || uid.isEmpty || _threadId.isEmpty) return;
    if (!_recordingAudio && !_audioStopRequested) return;
    if (!_recordingAudio) return;
    if (_speechListening) {
      await _speechToText.stop();
      final transcript = _voiceTranscript.trim();
      _speechListening = false;
      if (mounted) setState(() => _recordingAudio = false);
      if (transcript.isEmpty) {
        if (!mounted) return;
        await AppMessagePopup.show(
          context,
          message: 'I could not understand that voice message. Please try again.',
          isError: true,
        );
        return;
      }
      await _supportChatRepository.sendUserMessage(
        threadId: _threadId,
        senderId: uid,
        text: transcript,
        messageType: 'voice_transcript',
      );
      if (mounted) setState(() => _awaitingAiReply = true);
      unawaited(_sendAiReply(uid: uid, userText: transcript));
      return;
    }
    final path = await _audioRecorder.stop();
    if (mounted) {
      setState(() => _recordingAudio = false);
    }
    if (path == null || path.isEmpty) return;
    final bytes = await File(path).readAsBytes();
    if (bytes.isEmpty) return;
    await _supportChatRepository.sendUserMessage(
      threadId: _threadId,
      senderId: uid,
      text: 'Voice note sent to Support Team',
      messageType: 'audio',
      audioBase64: base64Encode(bytes),
      audioMimeType: 'audio/mp4',
    );
    await _supportChatRepository.persistAiReply(
      threadId: _threadId,
      reply: const HomeOwnerAiChatReply(
        text:
            'Voice note received. Our Support Team will review it and follow up. For AI guidance, please type your question so I can help with general design and fabrication information.',
      ),
    );
  }

  Future<void> _playAudioMessage(
    String messageId,
    String audioBase64,
    String audioMimeType,
  ) async {
    if (_playingAudioMessageId == messageId) {
      await _audioPlayer.stop();
      if (mounted) setState(() => _playingAudioMessageId = null);
      return;
    }
    final bytes = base64Decode(audioBase64);
    if (bytes.isEmpty) return;
    final dir = await getTemporaryDirectory();
    final ext = audioMimeType.contains('aac') || audioMimeType.contains('mp4')
        ? 'm4a'
        : 'bin';
    final path = '${dir.path}/play_$messageId.$ext';
    await File(path).writeAsBytes(bytes, flush: true);
    if (mounted) setState(() => _playingAudioMessageId = messageId);
    await _audioPlayer.stop();
    await _audioPlayer.play(DeviceFileSource(path));
    if (mounted) setState(() => _playingAudioMessageId = null);
  }

  Future<void> _sendAiReply({
    required String uid,
    required String userText,
  }) async {
    if (_threadId.isEmpty) return;
    try {
      final reply = await _aiClient.sendRichMessage(
        history: _historyForAi(uid),
        userMessage: userText,
      );
      await _supportChatRepository.persistAiReply(
        threadId: _threadId,
        reply: reply,
      );
    } catch (error) {
      final fallback =
          error.toString().replaceFirst('Bad state: ', '').trim().isEmpty
          ? 'Sorry, I am having trouble replying right now. Please try again in a moment.'
          : error.toString().replaceFirst('Bad state: ', '').trim();
      await _supportChatRepository.persistFallbackAiReply(
        threadId: _threadId,
        fallbackText: fallback,
      );
    }
  }

  Future<void> _send() async {
    await _sendText(_messageController.text);
  }

  Future<void> _pickAndSendPhoto() async {
    if (_sendingPhoto || _threadId.isEmpty) return;
    final uid = HomeownerAuthSessionUseCase.instance.authenticatedUser?.uid;
    if (uid == null || uid.isEmpty) return;

    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 100,
    );
    if (picked == null || !mounted) return;

    setState(() => _sendingPhoto = true);
    try {
      final b64 = await compressImageFileToBase64Jpeg(picked.path);
      if (!mounted) return;
      if (b64 == null) {
        await AppMessagePopup.show(
          context,
          message:
              'Image is still too large after compression. Try a smaller photo.',
          isError: true,
        );
        return;
      }
      await _supportChatRepository.sendUserMessage(
        threadId: _threadId,
        senderId: uid,
        text: kBidChatImagePlaceholderText,
        messageType: kBidChatMessageTypeImage,
        imageBase64: b64,
      );
    } catch (e) {
      if (mounted) {
        await AppMessagePopup.show(
          context,
          message: 'Could not send photo: $e',
          isError: true,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _sendingPhoto = false);
      }
    }
  }

  Future<void> _sendText(String rawText) async {
    final text = rawText.trim();
    final uid = HomeownerAuthSessionUseCase.instance.authenticatedUser?.uid;
    if (text.isEmpty || uid == null || uid.isEmpty || _threadId.isEmpty) {
      return;
    }
    _messageController.clear();
    _hasInputNotifier.value = false;
    setState(() {});

    try {
      await _supportChatRepository.sendUserMessage(
        threadId: _threadId,
        senderId: uid,
        text: text,
      );
      if (mounted) {
        setState(() => _awaitingAiReply = true);
      }
      unawaited(_sendAiReply(uid: uid, userText: text));
    } catch (e) {
      if (mounted) {
        await AppMessagePopup.show(
          context,
          message: 'Could not send: $e',
          isError: true,
        );
      }
    }
  }

  String _timeLabel(DateTime? createdAt) {
    if (createdAt == null) return '';
    return DateFormat.jm().format(createdAt.toLocal());
  }

  @override
  Widget build(BuildContext context) {
    final uid =
        HomeownerAuthSessionUseCase.instance.authenticatedUser?.uid ?? '';
    final headerIcon = Icons.support_agent_rounded;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final background = isDark
        ? AppColors.darkBackground
        : const Color(0xFFF0F5F3);
    final mutedText = isDark
        ? AppColors.darkMutedText
        : const Color(0xFF797C7B);

    return ResponsivePage(
      designWidth: _designWidth,
      designHeight: _designHeight,
      backgroundColor: background,
      statusBarForegroundColor: isDark ? Colors.white : Colors.black,
      resizeToAvoidBottomInset: true,
      builder: (context, data) {
        final contentWidth = (data.width * 0.92).clamp(320.0, 860.0);
        final horizontalInset = ((data.width - contentWidth) / 2).clamp(
          16.0,
          72.0,
        );
        if (uid.isEmpty) {
          return Column(
            children: [
              _buildHeader(context, data, _chatTitle, headerIcon),
              Expanded(
                child: Center(
                  child: Padding(
                    padding: EdgeInsets.all(data.sx(24)),
                    child: Text(
                      'Sign in to contact support.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: mutedText,
                        fontSize: data.sp(14).clamp(12.0, 14.0),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        }

        return Column(
          children: [
            _buildHeader(context, data, _chatTitle, headerIcon),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  horizontalInset,
                  data.sy(16),
                  horizontalInset,
                  data.sy(12),
                ),
                children: [
                  _buildIntroCard(data),
                  SizedBox(height: data.sy(14)),
                  if (_messages.isEmpty) _buildStarterPrompts(data),
                  for (final message in _messages) ...[
                    Padding(
                      padding: EdgeInsets.only(bottom: data.sy(16)),
                      child: (() {
                        final senderId = message.senderId;
                        final text = message.text;
                        final designSuggestions = message.designSuggestions;
                        final isImage =
                            message.messageType == kBidChatMessageTypeImage &&
                            message.imageBase64.trim().isNotEmpty;
                        final isAudio =
                            message.messageType == 'audio' &&
                            message.audioBase64.trim().isNotEmpty;
                        Uint8List? imageBytes;
                        if (isImage) {
                          try {
                            imageBytes = base64Decode(message.imageBase64);
                          } catch (_) {}
                        }
                        final visibleText =
                            isImage &&
                                text.trim() == kBidChatImagePlaceholderText
                            ? ''
                            : text;
                        final isMe = senderId == uid;
                        return isMe
                            ? _rightBubble(
                                data,
                                message.id,
                                visibleText,
                                _timeLabel(message.createdAt),
                                imageBytes: imageBytes,
                                audioBase64: isAudio ? message.audioBase64 : null,
                                audioMimeType: isAudio ? message.audioMimeType : null,
                              )
                            : _leftSupportBubble(
                                data,
                                messageId: message.id,
                                message: visibleText,
                                time: _timeLabel(message.createdAt),
                                imageBytes: imageBytes,
                                audioBase64: isAudio ? message.audioBase64 : null,
                                audioMimeType: isAudio ? message.audioMimeType : null,
                                designSuggestions: designSuggestions,
                              );
                      })(),
                    ),
                  ],
                  if (_awaitingAiReply)
                    Padding(
                      padding: EdgeInsets.only(bottom: data.sy(16)),
                      child: _typingBubble(data),
                    ),
                ],
              ),
            ),
            _buildComposer(data),
          ],
        );
      },
    );
  }

  Widget _buildHeader(
    BuildContext context,
    ResponsivePageData data,
    String title,
    IconData headerIcon,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        data.sx(20),
        data.sy(59) + 3,
        data.sx(20),
        data.sy(10),
      ),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        boxShadow: const [
          BoxShadow(
            color: Color(0x1F000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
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
                color: isDark ? AppColors.darkText : const Color(0xFF323232),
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
              headerIcon,
              color: AppColors.primaryGrStart,
              size: data.sr(24),
            ),
          ),
          SizedBox(width: data.sx(12)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: isDark
                        ? AppColors.darkText
                        : const Color(0xFF23323A),
                    fontSize: data.sp(16).clamp(15.0, 16.0),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: data.sy(2)),
                Text(
                  'AI help for estimates, inspiration, pricing, and app guidance',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: isDark
                        ? AppColors.darkMutedText
                        : const Color(0xFF6C7A74),
                    fontSize: data.sp(11).clamp(10.0, 11.0),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIntroCard(ResponsivePageData data) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: EdgeInsets.all(data.sr(16)),
      decoration: BoxDecoration(
        gradient: isDark
            ? null
            : const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFF9FCFA), Color(0xFFEAF4EF)],
              ),
        color: isDark ? AppColors.darkSurface : null,
        borderRadius: BorderRadius.circular(data.sr(22)),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : const Color(0xFFD8E7DE),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: data.sx(10),
              vertical: data.sy(6),
            ),
            decoration: BoxDecoration(
              color: isDark
                  ? AppColors.darkSurfaceElevated
                  : const Color(0xFFDDEDE3),
              borderRadius: BorderRadius.circular(data.sr(999)),
            ),
            child: Text(
              'Get Estimates Assistant',
              style: TextStyle(
                color: isDark ? AppColors.darkText : const Color(0xFF2A5B45),
                fontSize: data.sp(11).clamp(10.0, 11.0),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          SizedBox(height: data.sy(10)),
          Text(
            'Ask about real PKR pricing, supported estimates, or inspiration gallery designs.',
            style: TextStyle(
              color: isDark ? AppColors.darkText : const Color(0xFF1E2D27),
              fontSize: data.sp(15).clamp(14.0, 15.0),
              fontWeight: FontWeight.w700,
              height: 1.3,
            ),
          ),
          SizedBox(height: data.sy(6)),
          Text(
            'I can check saved product prices, suggest matching gallery designs, and calculate main gate, ceiling, or grill estimates from dimensions.',
            style: TextStyle(
              color: isDark ? AppColors.darkMutedText : const Color(0xFF5F6F68),
              fontSize: data.sp(12).clamp(11.0, 12.0),
              fontWeight: FontWeight.w500,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStarterPrompts(ResponsivePageData data) {
    return Wrap(
      spacing: data.sx(8),
      runSpacing: data.sy(8),
      children: [
        for (final prompt in _starterPrompts)
          InkWell(
            onTap: () => _sendText(prompt),
            borderRadius: BorderRadius.circular(data.sr(999)),
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: data.sx(12),
                vertical: data.sy(9),
              ),
              decoration: BoxDecoration(
                color: Theme.of(context).brightness == Brightness.dark
                    ? AppColors.darkSurface
                    : Colors.white,
                borderRadius: BorderRadius.circular(data.sr(999)),
                border: Border.all(
                  color: Theme.of(context).brightness == Brightness.dark
                      ? AppColors.darkBorder
                      : const Color(0xFFD7E5DC),
                ),
              ),
              child: Text(
                prompt,
                style: TextStyle(
                  color: Theme.of(context).brightness == Brightness.dark
                      ? AppColors.darkText
                      : const Color(0xFF274337),
                  fontSize: data.sp(12).clamp(11.0, 12.0),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _leftSupportBubble(
    ResponsivePageData data, {
    required String messageId,
    required String message,
    required String time,
    Uint8List? imageBytes,
    String? audioBase64,
    String? audioMimeType,
    List<HomeownerSupportChatDesignSuggestion> designSuggestions =
        const <HomeownerSupportChatDesignSuggestion>[],
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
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
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Support',
                style: TextStyle(
                  color: isDark
                      ? AppColors.darkMutedText
                      : const Color(0xFF646464),
                  fontSize: data.sp(14).clamp(13.0, 14.0),
                  fontWeight: FontWeight.w500,
                ),
              ),
              SizedBox(height: data.sy(6)),
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: data.width * 0.72),
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: data.sx(14),
                    vertical: data.sy(12),
                  ),
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppColors.darkSurface
                        : const Color(0xFFF8FCF9),
                    border: Border.all(color: const Color(0xFFA9D1BC)),
                    borderRadius: BorderRadius.only(
                      topRight: Radius.circular(data.sr(22)),
                      bottomLeft: Radius.circular(data.sr(22)),
                      bottomRight: Radius.circular(data.sr(22)),
                    ),
                  ),
                  child: audioBase64 != null
                      ? _audioBubble(
                          data,
                          messageId: messageId,
                          audioBase64: audioBase64,
                          audioMimeType: audioMimeType ?? 'audio/mp4',
                          isMine: false,
                        )
                      : _bubbleBody(
                          context,
                          data,
                          message: message,
                          imageBytes: imageBytes,
                          textStyle: TextStyle(
                            color: isDark
                                ? AppColors.darkText
                                : const Color(0xFF32433B),
                fontWeight: FontWeight.w500,
                            height: 1.5,
                          ),
                        ),
                ),
              ),
              if (time.isNotEmpty) ...[
                SizedBox(height: data.sy(6)),
                Text(
                  time,
                  style: TextStyle(
                    color: isDark
                        ? AppColors.darkMutedText
                        : const Color(0xFF797C7B),
                    fontSize: data.sp(10).clamp(9.0, 10.0),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
              if (designSuggestions.isNotEmpty) ...[
                SizedBox(height: data.sy(12)),
                _designSuggestionStrip(data, designSuggestions),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _rightBubble(
    ResponsivePageData data,
    String messageId,
    String text,
    String time, {
    Uint8List? imageBytes,
    String? audioBase64,
    String? audioMimeType,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Align(
      alignment: Alignment.centerRight,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: data.width * 0.7),
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: data.sx(14),
                vertical: data.sy(12),
              ),
              decoration: BoxDecoration(
                gradient: isDark ? null : AppColors.primaryGrGradient,
                color: isDark ? AppColors.darkSurfaceElevated : null,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(data.sr(22)),
                  bottomLeft: Radius.circular(data.sr(22)),
                  bottomRight: Radius.circular(data.sr(22)),
                ),
              ),
              child: audioBase64 != null
                  ? _audioBubble(
                      data,
                      messageId: messageId,
                      audioBase64: audioBase64,
                      audioMimeType: audioMimeType ?? 'audio/mp4',
                      isMine: true,
                    )
                  : _bubbleBody(
                      context,
                      data,
                      message: text,
                      imageBytes: imageBytes,
                      textStyle: TextStyle(
                        color: Colors.white,
                        fontSize: data.sp(13).clamp(12.0, 13.0),
                        fontWeight: FontWeight.w600,
                        height: 1.45,
                      ),
                    ),
            ),
          ),
          if (time.isNotEmpty) ...[
            SizedBox(height: data.sy(6)),
            Text(
              time,
              style: TextStyle(
                color: isDark
                    ? AppColors.darkMutedText
                    : const Color(0xFF797C7B),
                fontSize: data.sp(10).clamp(9.0, 10.0),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _bubbleBody(
    BuildContext context,
    ResponsivePageData data, {
    required String message,
    Uint8List? imageBytes,
    required TextStyle textStyle,
  }) {
    final bytes = imageBytes;
    final hasImage = bytes != null && bytes.isNotEmpty;
    final hasText = message.trim().isNotEmpty;
    if (!hasImage && !hasText) {
      return Text('…', style: textStyle);
    }
    final maxWidth = data.sx(220).clamp(160.0, 280.0);
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final cacheSide = (maxWidth * 2 * dpr).round().clamp(1, 4096);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (hasImage)
          ClipRRect(
            borderRadius: BorderRadius.circular(data.sr(12)),
            child: Image.memory(
              bytes,
              width: maxWidth,
              fit: BoxFit.cover,
              cacheWidth: cacheSide,
              cacheHeight: cacheSide,
              gaplessPlayback: true,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          ),
        if (hasImage && hasText) SizedBox(height: data.sy(8)),
        if (hasText) Text(message, style: textStyle),
      ],
    );
  }

  Widget _audioBubble(
    ResponsivePageData data, {
    required String messageId,
    required String audioBase64,
    required String audioMimeType,
    required bool isMine,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final playing = _playingAudioMessageId == messageId;
    final foreground = isMine
        ? Colors.white
        : (isDark ? AppColors.darkText : const Color(0xFF32433B));
    final mutedForeground = isMine
        ? Colors.white.withValues(alpha: 0.68)
        : (isDark ? AppColors.darkMutedText : const Color(0xFF7A8580));
    return InkWell(
      onTap: () => _playAudioMessage(messageId, audioBase64, audioMimeType),
      borderRadius: BorderRadius.circular(data.sr(16)),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: data.sx(2),
          vertical: data.sy(1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: data.sr(34),
              height: data.sr(34),
              decoration: BoxDecoration(
                color: isMine
                    ? Colors.white.withValues(alpha: 0.18)
                    : (isDark
                          ? AppColors.darkSurfaceElevated
                          : const Color(0xFFE8F0EC)),
                shape: BoxShape.circle,
              ),
              child: Icon(
                playing ? Icons.stop_rounded : Icons.play_arrow_rounded,
                color: isMine ? Colors.white : AppColors.primaryGrStart,
                size: data.sr(20),
              ),
            ),
            SizedBox(width: data.sx(10)),
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  playing ? 'Playing voice note' : 'Voice message',
                  style: TextStyle(
                    color: foreground,
                    fontSize: data.sp(12).clamp(11.0, 12.0),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: data.sy(5)),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(13, (index) {
                    const heights = <double>[5, 9, 13, 8, 16, 10, 6, 12, 15, 8, 11, 6, 9];
                    return Container(
                      width: data.sx(2),
                      height: data.sy(heights[index]),
                      margin: EdgeInsets.only(right: data.sx(2)),
                      decoration: BoxDecoration(
                        color: playing && index < 8
                            ? (isMine ? Colors.white : AppColors.primaryGrStart)
                            : mutedForeground,
                        borderRadius: BorderRadius.circular(data.sr(3)),
                      ),
                    );
                  }),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildComposer(ResponsivePageData data) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        data.sx(20),
        data.sy(14),
        data.sx(20),
        data.bottomOffset + data.sy(12),
      ),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        boxShadow: const [
          BoxShadow(
            color: Color(0x1A224630),
            blurRadius: 8,
            offset: Offset(0, -3),
          ),
        ],
      ),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: data.sx(12),
          vertical: data.sy(6),
        ),
        decoration: BoxDecoration(
          color: isDark
              ? AppColors.darkSurfaceElevated
              : const Color(0xFFF8F8F8),
          borderRadius: BorderRadius.circular(data.sr(26)),
          border: Border.all(
            color: isDark ? AppColors.darkBorder : const Color(0xFFE6E6E6),
          ),
        ),
        child: Row(
          children: [
            InkWell(
              onTap: _sendingPhoto ? null : _pickAndSendPhoto,
              borderRadius: BorderRadius.circular(data.sr(999)),
              child: Padding(
                padding: EdgeInsets.all(data.sr(7)),
                child: _sendingPhoto
                    ? SizedBox(
                        width: data.sr(18),
                        height: data.sr(18),
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: isDark
                              ? AppColors.darkMutedText
                              : AppColors.primaryGrStart,
                        ),
                      )
                    : Icon(
                        Icons.attach_file_rounded,
                        color: isDark
                            ? AppColors.darkMutedText
                            : AppColors.primaryGrStart,
                        size: data.sr(20),
                      ),
              ),
            ),
            SizedBox(width: data.sx(2)),
            GestureDetector(
              onTapDown: (_) => _onAudioPressDown(),
              onTapUp: (_) => _onAudioPressUp(),
              onTapCancel: _onAudioPressUp,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 140),
                padding: EdgeInsets.all(data.sr(7)),
                decoration: BoxDecoration(
                  color: _recordingAudio
                      ? const Color(0x14B42318)
                      : Colors.transparent,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.mic_rounded,
                  color: _recordingAudio
                      ? const Color(0xFFB42318)
                      : (isDark
                            ? AppColors.darkMutedText
                            : AppColors.primaryGrStart),
                  size: data.sr(20),
                ),
              ),
            ),
            SizedBox(width: data.sx(2)),
            Expanded(
              child: TextField(
                controller: _messageController,
                minLines: 1,
                maxLines: 4,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _send(),
                style: TextStyle(
                  color: isDark ? AppColors.darkText : const Color(0xFF646464),
                  fontSize: data.sp(13).clamp(12.0, 13.0),
                  fontWeight: FontWeight.w500,
                  height: 1.35,
                ),
                decoration: InputDecoration(
                  isDense: true,
                  border: InputBorder.none,
                  hintText: _recordingAudio
                      ? 'Release to send your voice note'
                      : 'Ask about estimates, pricing, or designs',
                  hintStyle: TextStyle(
                    color: isDark
                        ? AppColors.darkMutedText
                        : const Color(0xFF797C7B),
                    fontSize: data.sp(12).clamp(11.0, 12.0),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
            SizedBox(width: data.sx(8)),
            ValueListenableBuilder<bool>(
              valueListenable: _hasInputNotifier,
              builder: (context, hasInput, _) {
                return InkWell(
                  onTap: hasInput ? _send : null,
                  borderRadius: BorderRadius.circular(data.sr(999)),
                  child: Container(
                    width: data.sr(38).clamp(36.0, 40.0),
                    height: data.sr(38).clamp(36.0, 40.0),
                    decoration: BoxDecoration(
                      gradient: hasInput ? AppColors.primaryGrGradient : null,
                      color: hasInput
                          ? null
                          : (isDark
                                ? AppColors.darkSurface
                                : const Color(0xFFE5E7EB)),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.send_rounded,
                      color: hasInput
                          ? Colors.white
                          : (_recordingAudio
                                ? Colors.white
                                : (isDark
                                      ? AppColors.darkMutedText
                                      : const Color(0xFF9CA3AF))),
                      size: data.sr(18),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _typingBubble(ResponsivePageData data) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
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
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: data.sx(14),
            vertical: data.sy(12),
          ),
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkSurface : const Color(0xFFF8FCF9),
            borderRadius: BorderRadius.circular(data.sr(20)),
            border: Border.all(color: const Color(0xFFD7E5DC)),
          ),
          child: Text(
            'Checking pricing and designs…',
            style: TextStyle(
              color: isDark ? AppColors.darkMutedText : const Color(0xFF5F6F68),
              fontSize: data.sp(12).clamp(11.0, 12.0),
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _designSuggestionStrip(
    ResponsivePageData data,
    List<HomeownerSupportChatDesignSuggestion> items,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      height: data.sy(198).clamp(180.0, 220.0),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: items.length,
        separatorBuilder: (_, _) => SizedBox(width: data.sx(10)),
        itemBuilder: (context, index) {
          final item = items[index];
          final imageUrl = (item.imageUrl ?? '').trim();
          final fallback = (item.fallbackImageUrl ?? '').trim();
          final priceLabel =
              item.listedPricePkr != null && item.listedPricePkr! > 0
              ? 'PKR ${item.listedPricePkr}'
              : item.materialRatePerSqft != null &&
                    item.materialRatePerSqft! > 0
              ? 'PKR ${item.materialRatePerSqft!.round()} / sq ft'
              : '';
          return InkWell(
            onTap: () {
              AppRouter.push(
                context,
                AppRouter.homeOwnerInspirationProductDetails,
                arguments: {
                  'designId': item.designId,
                  if (item.productId != null) 'productId': item.productId,
                  'title': item.title,
                  if (imageUrl.isNotEmpty) 'previewImageUrl': imageUrl,
                  if (fallback.isNotEmpty) 'fallbackImageUrl': fallback,
                  if (item.galleryImageUrls.isNotEmpty)
                    'galleryImageUrls': item.galleryImageUrls,
                  if (item.description.trim().isNotEmpty)
                    'description': item.description,
                },
              );
            },
            borderRadius: BorderRadius.circular(data.sr(18)),
            child: Container(
              width: data.sx(168).clamp(150.0, 180.0),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkSurface : Colors.white,
                borderRadius: BorderRadius.circular(data.sr(18)),
                border: Border.all(
                  color: isDark
                      ? AppColors.darkBorder
                      : const Color(0xFFD7E5DC),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(data.sr(18)),
                    ),
                    child: SizedBox(
                      height: data.sy(104).clamp(96.0, 116.0),
                      width: double.infinity,
                      child: imageUrl.isEmpty
                          ? Container(
                              color: isDark
                                  ? AppColors.darkSurfaceElevated
                                  : const Color(0xFFF1F5F3),
                            )
                          : FirestoreImage(
                              uri: imageUrl,
                              fit: BoxFit.cover,
                              fallbackUri: fallback.isEmpty ? null : fallback,
                            ),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.all(data.sr(10)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: isDark
                                  ? AppColors.darkText
                                  : const Color(0xFF23323A),
                              fontSize: data.sp(12).clamp(11.0, 12.0),
                              fontWeight: FontWeight.w700,
                              height: 1.25,
                            ),
                          ),
                          SizedBox(height: data.sy(6)),
                          Text(
                            [
                              item.category,
                              item.subcategory,
                            ].where((e) => e.trim().isNotEmpty).join(' · '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: isDark
                                  ? AppColors.darkMutedText
                                  : const Color(0xFF6C7A74),
                              fontSize: data.sp(10).clamp(9.0, 10.0),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Spacer(),
                          if (priceLabel.isNotEmpty)
                            Text(
                              priceLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: AppColors.primaryGrStart,
                                fontSize: data.sp(11).clamp(10.0, 11.0),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                        ],
                      ),
                    ),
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
