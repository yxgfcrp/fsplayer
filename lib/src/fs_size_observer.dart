import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:fsplayer/fsplayer.dart';



class FsSizeObserver extends SingleChildRenderObjectWidget {
  const FsSizeObserver({
    super.key,
    required this.playerId,
    required super.child,
  });

  final int playerId;

  @override
  RenderObject createRenderObject(BuildContext context) {
    print('================================');
    return _RenderSizeObserver(
      MediaQuery.devicePixelRatioOf(context),
      playerId,
    );
  }

  @override
  void updateRenderObject(
    BuildContext context,
    covariant RenderProxyBox renderObject,
  ) {
    (renderObject as _RenderSizeObserver).update(
      playerId: playerId,
      dpr: MediaQuery.devicePixelRatioOf(context),
    );
  }
}

class _RenderSizeObserver extends RenderProxyBox {
  _RenderSizeObserver(this._dpr, this._playerId);

  int _playerId;
  double _dpr;
  int _lastId = FsPlayerController.kUninitializedPlayerId;
  int _lastW = 0;
  int _lastH = 0;
  bool _scheduled = false;

  void update({required int playerId, required double dpr}) {
    if (_playerId == playerId && _dpr == dpr) return;
    _playerId = playerId;
    _dpr = dpr;
    _scheduleSync();
  }

  @override
  void performLayout() {
    super.performLayout();
    _scheduleSync();
  }

  void _scheduleSync() {
    if (_scheduled) return;
    _scheduled = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      if (!attached || !hasSize) return;
      if (_playerId == FsPlayerController.kUninitializedPlayerId) return;

      final int w = (size.width * _dpr).round();
      final int h = (size.height * _dpr).round();
      if (w <= 0 || h <= 0) return;
      if (_lastId == _playerId && _lastW == w && _lastH == h) return;

      _lastId = _playerId;
      _lastW = w;
      _lastH = h;
      print('--------->$w=========>$h');
      FsPlayerPlatform.instance.setSurfaceSize(_playerId, w, h);
    });
  }
}
