import 'package:anime_flow/features/play/presentation/providers/play_dependencies.dart';

import 'dart:async';

import 'package:anime_flow/core/utils/android_tv.dart';
import 'package:anime_flow/shared/models/enums/video_controls_icon_type.dart';
import 'package:flutter/services.dart';
import 'package:anime_flow/features/play/application/play_session.dart';
import 'package:anime_flow/features/play/presentation/providers/play_session_provider.dart';
import 'package:anime_flow/features/play/presentation/providers/playback_info_provider.dart';
import 'package:anime_flow/features/play/presentation/extensions/video_fit_presentation.dart';
import 'package:anime_flow/features/play/presentation/providers/play_provider.dart';
import 'package:anime_flow/features/play/presentation/providers/video_ui_provider.dart';
import 'package:anime_flow/features/play/presentation/providers/video_source_provider.dart';
import 'package:anime_flow/features/play/presentation/providers/episodes_provider.dart';
import 'package:anime_flow/features/play/presentation/widgets/danmaku/danmaku_view.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'face_analysis_overlay.dart';
import 'gesture/desktop_gesture_detector.dart';
import 'gesture/mobile_gesture_detector.dart';
import 'ui/control/bottom_area_control.dart';
import 'ui/control/middle_area_control.dart';
import 'ui/control/right_area_control.dart';
import 'ui/control/top_area_control.dart';
import 'ui/screenshot_preview.dart';

import 'package:riverpod_annotation/experimental/scope.dart';
import 'package:anime_flow/features/anime_info/presentation/providers/anime_info_provider.dart';
import 'package:anime_flow/features/play/presentation/providers/play_query_providers.dart';
import 'package:anime_flow/features/play/presentation/providers/danmaku_state_provider.dart';

@Dependencies([
  playSession,
  PlaybackInfo,
  PlayStateNotifier,
  VideoUiNotifier,
  VideoSourceNotifier,
  Episodes,
  playExtra,
  AnimeInfo,
  subjectOnlineCount,
  DanmakuStateNotifier,
])
class PlayerView extends ConsumerStatefulWidget {
  const PlayerView({super.key});

  @override
  ConsumerState<PlayerView> createState() => _PlayerViewState();
}

class _PlayerViewState extends ConsumerState<PlayerView> {
  late final PlaySession playController;
  late final VideoUiNotifier videoUiStateController;
  late final VideoSourceNotifier videoSourceController;
  late final void Function() stopObservingWindow;
  int lastEpisodeIndex = 0;
  final _tvSurfaceFocus = FocusNode(debugLabel: 'TV video');
  final _tvPlayButtonFocus = FocusNode(debugLabel: 'TV play button');
  final _tvSourceButtonFocus = FocusNode(debugLabel: 'TV source button');

  @override
  void initState() {
    super.initState();
    playController = ref.read(playSessionProvider);
    videoUiStateController = ref.read(videoUiProvider.notifier);
    videoSourceController = ref.read(videoSourceProvider.notifier);

    stopObservingWindow = ref
        .read(playbackDeviceProvider)
        .observeWindow(
          onRestore: videoUiStateController.checkDesktopFullscreen,
          onFullscreen: videoUiStateController.setIsFullscreen,
        );
  }

  @override
  void dispose() {
    stopObservingWindow();
    _tvSourceButtonFocus.dispose();
    _tvPlayButtonFocus.dispose();
    _tvSurfaceFocus.dispose();
    super.dispose();
  }

  KeyEventResult _handleTvKey(FocusNode node, KeyEvent event) {
    final key = event.logicalKey;
    final playPause =
        key == LogicalKeyboardKey.mediaPlayPause ||
        (node.hasPrimaryFocus &&
            (key == LogicalKeyboardKey.select ||
                key == LogicalKeyboardKey.enter));
    if (playPause) {
      if (event is KeyDownEvent && playController.playOrPauseVideo()) {
        videoUiStateController.showTopIndicator(
          VideoControlsIndicatorType.playStatusIndicator,
        );
      }
      return KeyEventResult.handled;
    }
    if (!node.hasPrimaryFocus || event is KeyUpEvent) {
      return KeyEventResult.ignored;
    }
    if (key == LogicalKeyboardKey.arrowDown ||
        key == LogicalKeyboardKey.arrowUp) {
      if (event is KeyDownEvent) {
        videoUiStateController.restartControlsAutoHideTimer();
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || !_tvSurfaceFocus.hasPrimaryFocus) return;
          if (key == LogicalKeyboardKey.arrowUp &&
              _tvSourceButtonFocus.context != null &&
              _tvSourceButtonFocus.canRequestFocus) {
            _tvSourceButtonFocus.requestFocus();
          } else {
            _tvPlayButtonFocus.requestFocus();
          }
        });
      }
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowLeft ||
        key == LogicalKeyboardKey.arrowRight) {
      final position = ref.read(playStateProvider).position;
      final step = key == LogicalKeyboardKey.arrowLeft ? -10 : 10;
      playController.seekTo(position + Duration(seconds: step));
      videoUiStateController.restartControlsAutoHideTimer();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  /// 请求自动选择资源。
  void requestAutoSelectResource() {
    videoSourceController.autoSelectAvailableResource(
      force: true,
      preferCurrentWebsite: true,
    );
    videoUiStateController.showParsingIndicator();
  }

  @override
  Widget build(BuildContext context) {
    // 监听集数变化：首次设置或切换集数时重新选择资源
    ref.listen<int>(
      episodesProvider.select((state) => state.asData?.value.episodeIndex ?? 0),
      (previous, episode) {
        // 本地剧集由 PlayPage 打开，不触发在线选源。
        if (ref.read(playExtraProvider).isOfflineMode) return;
        if (episode <= 0 || episode == lastEpisodeIndex) {
          return;
        }
        lastEpisodeIndex = episode;
        // 首次设置集数时无需停止播放或清弹幕
        if (previous != null && previous > 0) {
          playController.clearDanmakuIfEpisodeMismatch(episode);
          videoSourceController.resetManualSelection();
          videoSourceController.resetAutoSelectionForCurrentEpisode();
          unawaited(playController.stop());
        }
        requestAutoSelectResource();
      },
    );
    final middleArea = MiddleAreaControl(
      readCacheSpeed: playController.playbackCoordinator.readCacheSpeed,
    );
    final isTv = AndroidTv.active;
    if (isTv) {
      ref.listen(videoUiProvider.select((state) => state.isShowControlsUi), (
        previous,
        visible,
      ) {
        if (previous == true &&
            !visible &&
            ModalRoute.of(context)?.isCurrent == true) {
          _tvSurfaceFocus.requestFocus();
        }
      });
    }
    final overlayAnalysis = kDebugMode ? playController.faceAnalysis : null;
    final player = Stack(
      children: [
        /// 视频层
        Consumer(
          builder: (context, ref, child) {
            final (videoFit, kernel, switching) = ref.watch(
              playStateProvider.select(
                (state) =>
                    (state.videoFit, state.kernel, state.switchingKernel),
              ),
            );
            return Positioned.fill(
              child: KeyedSubtree(
                key: ValueKey((kernel, switching)),
                child: ref.watch(playerSurfaceProvider)(
                  playController.playbackCoordinator.videoSurface,
                  videoFit.boxFit,
                ),
              ),
            );
          },
        ),

        /// 弹幕层
        const Positioned.fill(child: DanmakuView()),
        // 在视频显示区域绘制人脸检测结果的调试矩形框 (尽在debug模式启用)
        if (overlayAnalysis case final analysis?)
          Positioned.fill(
            child: Consumer(
              builder: (context, ref, child) {
                final fit = ref.watch(
                  playStateProvider.select((state) => state.videoFit),
                );
                return FaceAnalysisOverlay(analysis: analysis, fit: fit.boxFit);
              },
            ),
          ),

        /// UI层
        Positioned.fill(
          child: Stack(
            children: [
              Positioned.fill(
                child: isTv
                    ? middleArea
                    : ref.read(playbackDeviceProvider).isMobile
                    ? MobileGestureDetector(child: middleArea)
                    : DesktopGestureDetector(child: middleArea),
              ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: TopAreaControl(
                  tvSourceButtonFocus: isTv ? _tvSourceButtonFocus : null,
                ),
              ),
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: BottomAreaControl(
                  tvPlayButtonFocus: isTv ? _tvPlayButtonFocus : null,
                ),
              ),
              const Positioned(
                right: 0,
                top: 0,
                bottom: 0,
                child: RightAreaControl(),
              ),
              const ScreenshotPreviewOverlay(),
            ],
          ),
        ),
      ],
    );
    if (!isTv) return player;
    return Focus(
      focusNode: _tvSurfaceFocus,
      autofocus: true,
      skipTraversal: true,
      onKeyEvent: _handleTvKey,
      child: Focus(
        canRequestFocus: false,
        onFocusChange: (hasFocus) {
          // Focus callbacks can run while the widget tree is being updated.
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            final popupOpen = ModalRoute.of(context)?.isCurrent == false;
            videoUiStateController.setTvControlsFocused(
              popupOpen ||
                  (_tvSurfaceFocus.hasFocus &&
                      !_tvSurfaceFocus.hasPrimaryFocus),
            );
          });
        },
        child: player,
      ),
    );
  }
}
