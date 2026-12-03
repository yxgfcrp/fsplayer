import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:fsplayer/fsplayer.dart';



class _PcmDebugInfo {
  const _PcmDebugInfo({
    this.sampleRate = 0,
    this.channels = 0,
    this.sampleCount = 0,
    this.peakLevel = 0.0,
    this.previewSamples = const [],
    this.frameCount = 0,
    this.isFlushed = false,
  });

  final int sampleRate;
  final int channels;
  final int sampleCount;
  final double peakLevel;
  final List<int> previewSamples;
  final int frameCount;
  final bool isFlushed;
}
const String kVideoUrl =
    'https://sf1-cdn-tos.huoshanstatic.com/obj/media-fe/xgplayer_doc_video/hls/xgplayer-demo.m3u8';
const String kSubtitleUrl = 'https://unified-streaming.com';

final List<FsOption> kDefaultOptions = [
  FsOption.player('mediacodec', 1),
  FsOption.player('mediacodec-hevc', 1),
  FsOption.player('mediacodec-auto-rotate', 1),
  FsOption.player('mediacodec-handle-resolution-change', 1),
  FsOption.format('probesize', 512000),
  FsOption.format('analyzeduration', 1000000),
  FsOption.player('subtitle', 1),
];

const String kAssContent = '''[Script Info]
Title: FSPlayer ASS Style Test
ScriptType: v4.00+
PlayResX: 1280
PlayResY: 720
ScaledBorderAndShadow: yes
[V4+ Styles]
Format: Name, Fontname, Fontsize, PrimaryColour, SecondaryColour, OutlineColour, BackColour, Bold, Italic, Underline, StrikeOut, ScaleX, ScaleY, Spacing, Angle, BorderStyle, Outline, Shadow, Alignment, MarginL, MarginR, MarginV, Encoding
Style: Default,Arial,44,&H00FFFFFF,&H0000FFFF,&H00FF6600,&H80000000,-1,0,0,0,100,100,0,0,1,2.5,1,2,30,30,35,1
Style: TopNote,Arial,36,&H0000FF7F,&H0000FFFF,&H00003300,&H99000000,-1,0,0,0,100,100,0,0,3,2,0,8,30,30,30,1
[Events]
Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text
Dialogue: 0,0:00:01.00,0:00:05.00,Default,,0,0,0,,【第1条】1s~5s 显示4s，间隔4s
Dialogue: 0,0:00:09.00,0:00:14.00,TopNote,,0,0,0,,▲ 第2条（顶部）9s~14s 显示5s，间隔4s
Dialogue: 0,0:00:18.00,0:00:22.00,Default,,0,0,0,,【第3条】18s~22s 显示4s，间隔5s
Dialogue: 0,0:00:27.00,0:00:33.00,Default,,0,0,0,,【第4条】27s~33s 显示6s，间隔5s
Dialogue: 0,0:00:38.00,0:00:42.00,TopNote,,0,0,0,,▲ 第5条（顶部）38s~42s 显示4s，间隔4s
Dialogue: 0,0:00:46.00,0:00:51.00,Default,,0,0,0,,【第6条】46s~51s 显示5s，间隔4s
Dialogue: 0,0:00:55.00,0:00:59.00,Default,,0,0,0,,【第7条】55s~59s 显示4s，间隔6s
Dialogue: 0,0:01:05.00,0:01:10.00,TopNote,,0,0,0,,▲ 第8条（顶部）65s~70s 显示5s，间隔6s
Dialogue: 0,0:01:16.00,0:01:22.00,Default,,0,0,0,,【第9条】76s~82s 显示6s，间隔6s
Dialogue: 0,0:01:28.00,0:01:34.00,Default,,0,0,0,,【第10条】88s~94s 显示6s 收尾（超出视频尾部可忽略）
''';

const String kAssContent1 = '''[Script Info]
Title: FSPlayer ASS Style Test
ScriptType: v4.00+
PlayResX: 1280
PlayResY: 720
ScaledBorderAndShadow: yes
[V4+ Styles]
Format: Name, Fontname, Fontsize, PrimaryColour, SecondaryColour, OutlineColour, BackColour, Bold, Italic, Underline, StrikeOut, ScaleX, ScaleY, Spacing, Angle, BorderStyle, Outline, Shadow, Alignment, MarginL, MarginR, MarginV, Encoding
Style: Default,Arial,56,&H0000FFFF,&H000000FF,&H00101010,&HAA000000,-1,0,0,0,100,100,0,0,1,3.5,2,2,40,40,50,1
Style: TopNote,Arial,48,&H00FFFF00,&H0000FFFF,&H00101010,&HAA000000,-1,0,0,0,100,100,0,0,3,3,1.5,8,40,40,45,1
[Events]
Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text
Dialogue: 0,0:00:00.50,0:00:04.00,Default,,0,0,0,,【测试1】0.5s~4s 加载后应立刻可见
Dialogue: 0,0:00:05.00,0:00:09.00,TopNote,,0,0,0,,▲ 【测试2】5s~9s 顶部样式
Dialogue: 0,0:00:10.00,0:00:14.00,Default,,0,0,0,,【测试3】10s~14s 普通样式
Dialogue: 0,0:00:16.00,0:00:20.00,Default,,0,0,0,,【测试4】16s~20s 挂载后检查
Dialogue: 0,0:00:22.00,0:00:26.00,TopNote,,0,0,0,,▲ 【测试5】22s~26s 切轨道后检查
Dialogue: 0,0:00:28.00,0:00:33.00,Default,,0,0,0,,【测试6】28s~33s 切回默认轨检查
Dialogue: 0,0:00:36.00,0:00:41.00,Default,,0,0,0,,【测试7】36s~41s 间隔5s
Dialogue: 0,0:00:44.00,0:00:49.00,TopNote,,0,0,0,,▲ 【测试8】44s~49s 间隔5s
Dialogue: 0,0:00:52.00,0:00:57.00,Default,,0,0,0,,【测试9】52s~57s 间隔5s
Dialogue: 0,0:01:00.00,0:01:06.00,Default,,0,0,0,,【测试10】60s~66s 收尾
''';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'FSPlayer Demo',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF3F51B5),
          brightness: Brightness.dark,
        ),
        cardTheme: const CardThemeData(
          elevation: 0,
          margin: EdgeInsets.only(top: 8),
          shape: RoundedRectangleBorder(
            side: BorderSide(color: Color(0xFF2A2A2A)),
            borderRadius: BorderRadius.all(Radius.circular(8)),
          ),
        ),
      ),
      home: const FsPlayerFullDemoPage(),
    );
  }
}

class FsPlayerFullDemoPage extends StatefulWidget {
  const FsPlayerFullDemoPage({super.key});

  @override
  State<FsPlayerFullDemoPage> createState() => _FsPlayerFullDemoPageState();
}

class _FsPlayerFullDemoPageState extends State<FsPlayerFullDemoPage> {
  late FsPlayerController _controller;

  FsVideoViewType _currentViewType = FsVideoViewType.textureView;
  String _statusLog = '准备初始化...';

  // 本地状态（避免依赖 controller value 触发 UI 重绘）
  double _speed = 1.0;
  double _volume = 1.0;
  double _brightness = 1.0;
  double _saturation = 1.0;
  double _contrast = 1.0;
  double _rotX = 0, _rotY = 0, _rotZ = 0;

  FsSnapshotType _snapType = FsSnapshotType.screen;
  FsAudioChannel _channel = FsAudioChannel.stereo;
  FsScalingMode _scaling = FsScalingMode.aspectFit;
  FsLogLevel _logLevel = FsLogLevel.error;


  StreamSubscription<FsAudioPcmEvent>? _pcmSub;
  bool _isPcmListening = false;
  final ValueNotifier<_PcmDebugInfo> _pcmNotifier = ValueNotifier(
    const _PcmDebugInfo(),
  );

  @override
  void initState() {
    super.initState();
    _controller = _makeController(_currentViewType);
    _controller
        .initialize()
        .then((_) => _log('初始化成功'))
        .catchError((e) => _log('初始化失败: $e'));
    
  }

  // 开启 PCM 监听
  void _startPcmListen() {
    _pcmSub?.cancel();
    setState(() => _isPcmListening = true);

    _pcmSub = _controller.onAudioPcm.listen((event) {
      if (event.isFlushed || event.samples.isEmpty) {
        _pcmNotifier.value = _PcmDebugInfo(
          sampleRate: event.sampleRate,
          channels: event.channels,
          isFlushed: true,
        );
        return;
      }

      // 计算当前帧最大振幅（0.0 ~ 1.0）
      int maxAmp = 0;
      final samples = event.samples;
      for (int i = 0; i < samples.length; i += 4) {
        final amp = samples[i].abs();
        if (amp > maxAmp) maxAmp = amp;
      }

      // 截取前 12 个采样点用于界面实时预览
      final previewCount = samples.length < 12 ? samples.length : 12;
      final preview = samples.sublist(0, previewCount).toList();

      _pcmNotifier.value = _PcmDebugInfo(
        sampleRate: event.sampleRate,
        channels: event.channels,
        sampleCount: samples.length,
        peakLevel: (maxAmp / 32768.0).clamp(0.0, 1.0),
        previewSamples: preview,
        frameCount: _pcmNotifier.value.frameCount + 1,
      );
    });
    _log('已开启实时 PCM 监听');
  }

  // 手动关闭 PCM 监听（底层原生会自动停止回调）
  Future<void> _stopPcmListen() async {
    await _pcmSub?.cancel();
    _pcmSub = null;
    if (mounted) {
      setState(() => _isPcmListening = false);
      _pcmNotifier.value = const _PcmDebugInfo();
      _log('已关闭 PCM 监听（原生已停止采集）');
    }
  }




  FsPlayerController _makeController(FsVideoViewType type) {
    return FsPlayerController.network(
      Uri.parse(kVideoUrl),
      autoPlay: true,
      viewType: type,
      options: kDefaultOptions,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    _pcmSub?.cancel();
    _pcmNotifier.dispose();
    super.dispose();
  }

  Future<void> _switchView(FsVideoViewType type) async {
    await _pcmSub?.cancel();
    _pcmSub = null;
    await _controller.dispose();

    final c = _makeController(type);
    setState(() => _currentViewType = type);
    _controller = c;
    await c.initialize();
    _log('视图切换: ${type.name}');

    // 如果切换前是开启状态，新视图初始化后自动恢复监听
    if (_isPcmListening) {
      _startPcmListen();
    }
  }

  void _log(String msg) {
    if (!mounted) return;
    print('-------->$msg');
    setState(() => _statusLog = msg);
  }


  // ==================== UI ====================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('FSPlayer Demo', style: TextStyle(fontSize: 16)),
        centerTitle: false,
      ),
      body: Column(
        children: [
          _buildPlayerArea(),
          _buildStatusPanel(),
          _buildSeekBar(),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(10, 4, 10, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ---------- 一、播放控制 ----------
                  _card('一、播放控制', [
                    ValueListenableBuilder<FsPlayerValue>(
                      valueListenable: _controller,
                      builder: (_, v, _) => Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _iconBtn(
                            v.isPlaying ? Icons.pause : Icons.play_arrow,
                            () => _controller.playOrPause(),
                          ),
                          _iconBtn(Icons.stop, () => _controller.pause()),
                          _iconBtn(
                            v.isLooping ? Icons.repeat_on : Icons.repeat,
                            () {
                              _controller.setLooping(!v.isLooping);
                              _log('循环: ${!v.isLooping}');
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    // 速度 + 音量：按钮步进
                    _stepperRow(
                      label: '速度',
                      value: _speed,
                      display: '${_speed.toStringAsFixed(2)}x',
                      onMinus: () {
                        final next = (_speed - 0.25).clamp(0.25, 3.0);
                        setState(() => _speed = next);
                        _controller.setPlaybackSpeed(next);
                      },
                      onPlus: () {
                        final next = (_speed + 0.25).clamp(0.25, 3.0);
                        setState(() => _speed = next);
                        _controller.setPlaybackSpeed(next);
                      },
                    ),
                    _stepperRow(
                      label: '音量',
                      value: _volume,
                      display: '${(_volume * 100).round()}%',
                      onMinus: () {
                        final next = (_volume - 0.1).clamp(0.0, 1.0);
                        setState(() => _volume = next);
                        _controller.setVolume(next);
                      },
                      onPlus: () {
                        final next = (_volume + 0.1).clamp(0.0, 1.0);
                        setState(() => _volume = next);
                        _controller.setVolume(next);
                      },
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const SizedBox(width: 40, child: Text('视图')),
                        Expanded(
                          child: SegmentedButton<FsVideoViewType>(
                            showSelectedIcon: false,
                            style: _segStyle,
                            segments: const [
                              ButtonSegment(
                                value: FsVideoViewType.textureView,
                                label: Text('Texture'),
                              ),
                              ButtonSegment(
                                value: FsVideoViewType.platformView,
                                label: Text('Platform'),
                              ),
                            ],
                            selected: {_currentViewType},
                            onSelectionChanged: (s) => _switchView(s.first),
                          ),
                        ),
                      ],
                    ),
                  ]),

                  // ---------- 二、截图 / 逐帧 / 缓冲 ----------
                  _card('二、截图 / 逐帧 / 缓冲', [
                    Row(
                      children: [
                        Expanded(
                          child: SegmentedButton<FsSnapshotType>(
                            showSelectedIcon: false,
                            style: _segStyle,
                            segments: FsSnapshotType.values
                                .map(
                                  (t) => ButtonSegment(
                                    value: t,
                                    label: Text(
                                      _snapLabel(t),
                                      style: const TextStyle(fontSize: 11),
                                    ),
                                  ),
                                )
                                .toList(),
                            selected: {_snapType},
                            onSelectionChanged: (s) =>
                                setState(() => _snapType = s.first),
                          ),
                        ),
                        const SizedBox(width: 6),
                        _smallBtn('截取', () => _snapshot(_snapType)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: _smallBtn('下一帧', () async {
                            await _controller.pause();
                            await _controller.stepToNextFrame();
                            _log('已步进到下一帧');
                          }),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: _smallBtn('查缓冲', () async {
                            final d = await FsPlayerPlatform.instance
                                .getPlayableDuration(_controller.playerId);
                            _log('已缓冲 ${d.inSeconds}s');
                          }),
                        ),
                      ],
                    ),
                  ]),

                  // ---------- 三、字幕 ----------
                  _card('三、字幕', [
                    Row(
                      children: [
                        Expanded(child: _smallBtn('本地ASS', _loadLocalAss)),
                        const SizedBox(width: 6),
                        Expanded(child: _smallBtn('在线SRT', _loadOnlineSrt)),
                        const SizedBox(width: 6),
                        Expanded(child: _smallBtn('仅挂载', _mountOnly)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(child: _smallBtn('修改字幕样式', _applySubStyle)),
                        const SizedBox(width: 6),
                        Expanded(child: _smallBtn('默认样式', _resetSubStyle)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    _delayStepper(
                      '字幕延迟',
                      () => _controller.value.subtitleExtraDelay,
                      (v) => _controller.setSubtitleExtraDelay(v),
                      (v) => _log('字幕延迟 ${v.toStringAsFixed(1)}s'),
                    ),
                    _delayStepper(
                      '音频延迟',
                      () => _controller.value.audioExtraDelay,
                      (v) => _controller.setAudioExtraDelay(v),
                      (v) => _log('音频延迟 ${v.toStringAsFixed(1)}s'),
                    ),
                  ]),

                  // ---------- 四、轨道与声道 ----------
                  _card('四、轨道与声道', [
                    Row(
                      children: [
                        const SizedBox(width: 40, child: Text('声道')),
                        Expanded(
                          child: SegmentedButton<FsAudioChannel>(
                            showSelectedIcon: false,
                            style: _segStyle,
                            segments: const [
                              ButtonSegment(
                                value: FsAudioChannel.stereo,
                                label: Text('立体声'),
                              ),
                              ButtonSegment(
                                value: FsAudioChannel.left,
                                label: Text('左'),
                              ),
                              ButtonSegment(
                                value: FsAudioChannel.right,
                                label: Text('右'),
                              ),
                            ],
                            selected: {_channel},
                            onSelectionChanged: (s) {
                              setState(() => _channel = s.first);
                              _controller.setAudioChannel(s.first);
                              _log('声道: ${s.first.name}');
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(child: _smallBtn('查看轨道', _showTracks)),
                        const SizedBox(width: 6),
                        Expanded(child: _smallBtn('查询选中', _querySelectedTrack)),
                      ],
                    ),
                  ]),

                  // ---------- 五、缩放与旋转 ----------
                  _card('五、缩放与旋转', [
                    Row(
                      children: [
                        const SizedBox(width: 40, child: Text('缩放')),
                        Expanded(
                          child: SegmentedButton<FsScalingMode>(
                            showSelectedIcon: false,
                            style: _segStyle,
                            segments: const [
                              ButtonSegment(
                                value: FsScalingMode.aspectFit,
                                label: Text('适应'),
                              ),
                              ButtonSegment(
                                value: FsScalingMode.aspectFill,
                                label: Text('铺满'),
                              ),
                              ButtonSegment(
                                value: FsScalingMode.fill,
                                label: Text('拉伸'),
                              ),
                            ],
                            selected: {_scaling},
                            onSelectionChanged: (s) {
                              setState(() => _scaling = s.first);
                              _controller.setScalingMode(s.first);
                              _log('缩放: ${s.first.name}');
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    // X/Y/Z：按钮步进 ±15°
                    _rotRow('X', _rotX, () => _setRotate(x: _rotX + 15)),
                    _rotRow('Y', _rotY, () => _setRotate(y: _rotY + 15)),
                    _rotRow('Z', _rotZ, () => _setRotate(z: _rotZ + 15)),
                  ]),

                  // ---------- 六、色彩滤镜 ----------
                  _card('六、色彩滤镜', [
                    _colorStepper('亮度', _brightness, (v) {
                      setState(() => _brightness = v);
                      _updateColor();
                    }),
                    _colorStepper('饱和度', _saturation, (v) {
                      setState(() => _saturation = v);
                      _updateColor();
                    }),
                    _colorStepper('对比度', _contrast, (v) {
                      setState(() => _contrast = v);
                      _updateColor();
                    }),
                  ]),

                  // ---------- 七、日志等级 ----------
                  _card('七、内核日志', [
                    Row(
                      children: [
                        const SizedBox(width: 40, child: Text('等级')),
                        Expanded(
                          child: SegmentedButton<FsLogLevel>(
                            showSelectedIcon: false,
                            style: _segStyle,
                            segments: const [
                              ButtonSegment(
                                value: FsLogLevel.debug,
                                label: Text('DEBUG'),
                              ),
                              ButtonSegment(
                                value: FsLogLevel.error,
                                label: Text('ERROR'),
                              ),
                              ButtonSegment(
                                value: FsLogLevel.silent,
                                label: Text('SILENT'),
                              ),
                            ],
                            selected: {_logLevel},
                            onSelectionChanged: (s) {
                              setState(() => _logLevel = s.first);
                              _controller.setLogLevel(s.first);
                              _log('日志: ${s.first.name}');
                            },
                          ),
                        ),
                      ],
                    ),
                  ]),

                  // ---------- 八、实时 PCM 音频数据 ----------
                  _card('八、实时 PCM 音频数据', [
                    Row(
                      children: [
                        Expanded(
                          child: _smallBtn(
                            _isPcmListening ? '关闭 PCM 监听' : '开启 PCM 监听',
                                () {
                              if (_isPcmListening) {
                                _stopPcmListen();
                              } else {
                                _startPcmListen();
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ValueListenableBuilder<_PcmDebugInfo>(
                      valueListenable: _pcmNotifier,
                      builder: (_, info, __) {
                        if (!_isPcmListening) {
                          return const Text(
                            '当前未开启（点击上方按钮实时接收音频采样）',
                            style: TextStyle(fontSize: 11, color: Colors.white38),
                          );
                        }
                        if (info.isFlushed) {
                          return const Text(
                            '缓冲区已清空 (Flushed)',
                            style: TextStyle(fontSize: 11, color: Colors.orangeAccent),
                          );
                        }
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // 1. 音频基础参数 + 回调帧数
                            Text(
                              '采样率: ${info.sampleRate}Hz · '
                                  '声道: ${info.channels}ch · '
                                  '单帧点数: ${info.sampleCount} · '
                                  '累计帧: ${info.frameCount}',
                              style: const TextStyle(
                                fontSize: 11,
                                color: Colors.cyanAccent,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                            const SizedBox(height: 6),
                            // 2. 实时音量电平条
                            Row(
                              children: [
                                const Text(
                                  '振幅 ',
                                  style: TextStyle(fontSize: 11, color: Colors.white70),
                                ),
                                Expanded(
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(3),
                                    child: LinearProgressIndicator(
                                      value: info.peakLevel,
                                      minHeight: 8,
                                      backgroundColor: Colors.white12,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        info.peakLevel > 0.8
                                            ? Colors.redAccent
                                            : Colors.greenAccent,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '${(info.peakLevel * 100).toStringAsFixed(0)}%',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Colors.white70,
                                    fontFeatures: [FontFeature.tabularFigures()],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            // 3. 原始 Int16 采样值预览
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: Colors.black38,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                'PCM[0..11]: ${info.previewSamples}',
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: Colors.white70,
                                  fontFamily: 'monospace',
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ]),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==================== 组件 ====================

  final ButtonStyle _segStyle = SegmentedButton.styleFrom(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 0),
    minimumSize: const Size(0, 32),
    textStyle: const TextStyle(fontSize: 11),
    visualDensity: VisualDensity.compact,
  );

  Widget _card(String title, List<Widget> children) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 12, color: Color(0xFFB0B0B0)),
            ),
            const SizedBox(height: 6),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _smallBtn(String label, VoidCallback onTap) {
    return FilledButton.tonal(
      onPressed: onTap,
      style: FilledButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        minimumSize: const Size(0, 32),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.compact,
        textStyle: const TextStyle(fontSize: 11),
      ),
      child: Text(label, overflow: TextOverflow.ellipsis),
    );
  }

  Widget _iconBtn(IconData icon, VoidCallback onTap) {
    return IconButton.filledTonal(
      onPressed: onTap,
      icon: Icon(icon, size: 20),
      constraints: const BoxConstraints.tightFor(width: 40, height: 40),
      padding: EdgeInsets.zero,
    );
  }

  /// 通用步进行（-  值  +  ）
  Widget _stepperRow({
    required String label,
    required double value,
    required String display,
    required VoidCallback onMinus,
    required VoidCallback onPlus,
  }) {
    return Row(
      children: [
        SizedBox(width: 60, child: Text(label)),
        IconButton(
          icon: const Icon(Icons.remove, size: 18),
          visualDensity: VisualDensity.compact,
          onPressed: onMinus,
        ),
        Expanded(
          child: Text(
            display,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.add, size: 18),
          visualDensity: VisualDensity.compact,
          onPressed: onPlus,
        ),
      ],
    );
  }

  /// 色彩步进（每次 ±0.1）
  Widget _colorStepper(
    String label,
    double value,
    ValueChanged<double> onChanged,
  ) {
    return _stepperRow(
      label: label,
      value: value,
      display: value.toStringAsFixed(2),
      onMinus: () => onChanged((value - 0.1).clamp(0.0, 2.0)),
      onPlus: () => onChanged((value + 0.1).clamp(0.0, 2.0)),
    );
  }

  /// 旋转步进行（每次 +90°，超过 180 回绕到 -180）
  Widget _rotRow(String axis, double value, VoidCallback onPlus) {
    return Row(
      children: [
        SizedBox(width: 40, child: Text('$axis 轴')),
        IconButton(
          icon: const Icon(Icons.rotate_left, size: 18),
          visualDensity: VisualDensity.compact,
          onPressed: () {
            final next = ((value - 90 + 180) % 360) - 180;
            _setRotateValue(axis, next);
          },
        ),
        Expanded(
          child: Text(
            '${value.toInt()}°',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.rotate_right, size: 18),
          visualDensity: VisualDensity.compact,
          onPressed: () {
            final next = ((value + 90 + 180) % 360) - 180;
            _setRotateValue(axis, next);
          },
        ),
        const SizedBox(width: 40),
      ],
    );
  }

  /// 延迟 ± 步进器
  Widget _delayStepper(
    String label,
    double Function() read,
    Future<void> Function(double) apply,
    void Function(double) onChanged,
  ) {
    final val = read();
    return Row(
      children: [
        SizedBox(width: 64, child: Text(label)),
        IconButton(
          icon: const Icon(Icons.remove_circle_outline, size: 20),
          visualDensity: VisualDensity.compact,
          onPressed: () async {
            final v = read() - 0.1;
            await apply(v);
            onChanged(v);
            setState(() {});
          },
        ),
        Expanded(
          child: Text(
            '${val.toStringAsFixed(1)} s',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.add_circle_outline, size: 20),
          visualDensity: VisualDensity.compact,
          onPressed: () async {
            final v = read() + 0.1;
            await apply(v);
            onChanged(v);
            setState(() {});
          },
        ),
      ],
    );
  }

  // ==================== 播放区 ====================

  Widget _buildPlayerArea() {
    return Stack(
      children: [
        FsPlayer(_controller, width: double.infinity, height: 220),
        Positioned.fill(
          child: ValueListenableBuilder<FsPlayerValue>(
            valueListenable: _controller,
            builder: (_, val, _) {
              final t = val.subtitleText;
              if (t == null || t.isEmpty) return const SizedBox.shrink();
              return Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    t,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      shadows: [Shadow(blurRadius: 4, color: Colors.black)],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildStatusPanel() {
    return ValueListenableBuilder<FsPlayerValue>(
      valueListenable: _controller,
      builder: (_, val, __) => Container(
        width: double.infinity,
        color: Colors.black26,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _statusLog,
              style: const TextStyle(color: Colors.greenAccent, fontSize: 11),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              '${val.playbackState.name} · '
              '${val.size.width.toInt()}x${val.size.height.toInt()} · '
              '缓冲 ${val.bufferingPercent}% · '
              '首帧 ${val.firstFrameRendered ? "✓" : "…"}',
              style: const TextStyle(color: Colors.white54, fontSize: 10),
            ),
          ],
        ),
      ),
    );
  }

  /// 进度：按钮 -10s / 显示时间 / +10s
  Widget _buildSeekBar() {
    return ValueListenableBuilder<FsPlayerValue>(
      valueListenable: _controller,
      builder: (_, val, __) {
        final pos = _fmt(val.position);
        final dur = _fmt(val.duration);
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          child: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.replay_10, size: 22),
                onPressed: () => _seek(-10),
                visualDensity: VisualDensity.compact,
              ),
              Expanded(
                child: Text(
                  '$pos / $dur',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.forward_10, size: 22),
                onPressed: () => _seek(10),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
        );
      },
    );
  }

  // ==================== 业务 ====================

  void _seek(int sec) =>
      _controller.seekTo(_controller.value.position + Duration(seconds: sec));

  String _snapLabel(FsSnapshotType t) => switch (t) {
    FsSnapshotType.screen => '屏幕',
    FsSnapshotType.origin => '原始帧',
    FsSnapshotType.effectSubtitleOrigin => '特效+字幕',
    FsSnapshotType.effectOrigin => '带色彩',
  };

  /// 修复：滑动/点击旋转时使用本地 _rotX/Y/Z 值驱动 setRotateDegrees
  Future<void> _setRotate({double? x, double? y, double? z}) async {
    final nx = x ?? _rotX;
    final ny = y ?? _rotY;
    final nz = z ?? _rotZ;
    setState(() {
      _rotX = nx;
      _rotY = ny;
      _rotZ = nz;
    });
    await _controller.setRotateDegrees(nx, ny, nz);
    _log('旋转 X:${nx.toInt()} Y:${ny.toInt()} Z:${nz.toInt()}');
  }

  void _setRotateValue(String axis, double v) {
    switch (axis) {
      case 'X':
        _setRotate(x: v);
        break;
      case 'Y':
        _setRotate(y: v);
        break;
      case 'Z':
        _setRotate(z: v);
        break;
    }
  }

  Future<void> _updateColor() async {
    await _controller.setColorPreference(
      brightness: _brightness,
      saturation: _saturation,
      contrast: _contrast,
    );
    _log(
      '色彩 亮:${_brightness.toStringAsFixed(1)} '
      '饱:${_saturation.toStringAsFixed(1)} '
      '对:${_contrast.toStringAsFixed(1)}',
    );
  }

  Future<void> _loadLocalAss() async {
    final file = File('${Directory.systemTemp.path}/fsplayer_test.ass');
    await file.writeAsString(kAssContent, flush: true);
    final ok = await _controller.loadThenActiveSubtitle(file.path);
    _log('本地 ASS: $ok');
  }

  Future<void> _loadOnlineSrt() async {
    final ok = await _controller.loadThenActiveSubtitle(kSubtitleUrl);
    _log('在线 SRT: $ok');
  }

  Future<void> _mountOnly() async {
    final file = File('${Directory.systemTemp.path}/fsplayer_test.ass');
    await file.writeAsString(kAssContent1, flush: true);
    // ret 是状态码（0成功/1已挂载），不是轨道索引
    final ret = await _controller.addOnlyExternalSubtitle(file.path);
    final tracks = await _controller.getTrackInfo();
    final subTracks = tracks.where((t) => t.trackType == FsTrackType.timedText);
    final realIndex = subTracks.isNotEmpty ? subTracks.last.index : -1;
    _log('挂载结果:$ret, 真实字幕索引:#$realIndex (请点查看轨道开启)');
  }

  Future<void> _applySubStyle() async {
    await _controller.setSubtitleStyle(
      const FsSubtitleConfig(
        forceOverride: 1,
        scale: 1.3,
        primaryColour: 0xFFFFFF00,
        outlineColour: 0xFF000000,
        backColour: 0x80000000,
        outline: 2.0,
        bottomMargin: 0.08,
      ),
    );
    _log('已应用黄色放大样式');
  }

  Future<void> _resetSubStyle() async {
    await _controller.setSubtitleStyle(const FsSubtitleConfig());
    _log('已恢复默认样式');
  }

  Future<void> _showTracks() async {
    final tracks = await _controller.getTrackInfo();
    if (!mounted) return;

    // 按类型分别查询选中索引
    final selectedMap = <FsTrackType, int>{};
    for (final type in [
      FsTrackType.video,
      FsTrackType.audio,
      FsTrackType.subtitle,
      FsTrackType.timedText,
    ]) {
      final idx = await _controller.getSelectedTrack(type);
      if (idx >= 0) selectedMap[type] = idx;
    }

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) {
          return AlertDialog(
            content: SizedBox(
              width: double.maxFinite,
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: tracks.length,
                itemBuilder: (_, i) {
                  final t = tracks[i];
                  final detail = [
                    t.trackType.name,
                    if (t.codec != null && t.codec!.isNotEmpty) t.codec!,
                    if (t.language != null && t.language!.isNotEmpty)
                      '语言:${t.language}',
                    if (t.width != null && t.height != null)
                      '${t.width}x${t.height}',
                    if (t.frameRate != null)
                      '${t.frameRate!.toStringAsFixed(1)}fps',
                    if (t.sampleRate != null) '${t.sampleRate}Hz',
                    if (t.channelCount != null) '${t.channelCount}ch',
                    if (t.bitrate != null) '${(t.bitrate! / 1000).round()}kbps',
                  ].join(' · ');

                  // 按轨道类型判断是否选中
                  final isSelected = selectedMap[t.trackType] == t.index;

                  return InkWell(
                    onTap: () {
                      setDlgState(() {
                        selectedMap[t.trackType] = t.index;
                      });
                      _controller.selectTrack(t.index);
                     //  _controller.seekTo(_controller.value.position);
                    },
                    child: ListTile(
                      dense: true,
                      leading: Icon(
                        isSelected
                            ? Icons.radio_button_checked
                            : Icons.radio_button_unchecked,
                        size: 20,
                        color: isSelected
                            ? Theme.of(ctx).colorScheme.primary
                            : null,
                      ),
                      title: Text('#${t.index} ${t.codec ?? ""}'),
                      subtitle: detail.isEmpty ? null : Text(detail),
                    ),
                  );
                },
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('完成'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _querySelectedTrack() async {
    final v = await _controller.getSelectedTrack(FsTrackType.video);
    final a = await _controller.getSelectedTrack(FsTrackType.audio);
    final s = await _controller.getSelectedTrack(FsTrackType.timedText);
    _log('选中 → 视频:$v 音频:$a 字幕:$s');
  }

  Future<void> _snapshot(FsSnapshotType type) async {
    _log('截取中 (${type.name})...');
    final bytes = await _controller.snapshot(type: type);
    if (!mounted) return;
    if (bytes == null || bytes.isEmpty) {
      _log('截屏失败（硬解暂停时可能取不到帧）');
      return;
    }
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('截屏 (${type.name})'),
        content: Image.memory(bytes),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('关闭'),
          ),
        ],
      ),
    );
  }

  String _fmt(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }
}
