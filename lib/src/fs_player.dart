import 'package:flutter/widgets.dart';
import 'package:fsplayer/src/fs_size_observer.dart';
import 'package:fsplayer_platform_interface/fsplayer_platform_interface.dart';

import 'fs_player_controller.dart';

class FsPlayer extends StatefulWidget {
  const FsPlayer(
    this.controller, {
    super.key,
    required this.width,
    required this.height,
    this.aspectRatio,
  });

  final double width;

  final double height;

  final double? aspectRatio;

  final FsPlayerController controller;

  @override
  State<FsPlayer> createState() => _FsPlayerState();
}

class _FsPlayerState extends State<FsPlayer> {
  late int _playerId;

  void _onControllerUpdate() {
    final int newPlayerId = widget.controller.playerId;
    if (newPlayerId != _playerId) {
      setState(() => _playerId = newPlayerId);
    }
  }

  @override
  void initState() {
    super.initState();
    _playerId = widget.controller.playerId;
    widget.controller.addListener(_onControllerUpdate);
  }

  @override
  void didUpdateWidget(FsPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onControllerUpdate);
      _playerId = widget.controller.playerId;
      widget.controller.addListener(_onControllerUpdate);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerUpdate);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {

    print('1111==================================>$_playerId');
    if (_playerId == FsPlayerController.kUninitializedPlayerId) {
      return SizedBox(width: widget.width, height: widget.height);
    }

    print('==================================>$_playerId');

    Widget videoView = FsPlayerPlatform.instance.buildView(_playerId);

    if (widget.controller.viewType == FsVideoViewType.textureView) {
      videoView = FsSizeObserver(playerId: _playerId, child: videoView);
    }

    if (widget.aspectRatio != null) {
      videoView = Center(
        child: AspectRatio(aspectRatio: widget.aspectRatio!, child: videoView),
      );
    }

    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: videoView,
    );
  }
}
