Pod::Spec.new do |s|
  s.name             = 'fsplayer_ios'
  s.version          = '1.0.0'
  s.summary          = 'fsplayer 视频播放器的 iOS 端原生实现插件（基于 FSPlayer 内核）。'
  s.description      = <<-DESC
fsplayer 视频播放器的 iOS 端原生实现插件，基于 FSPlayer（FFmpeg 8 + Metal 渲染内核），支持硬解播放、外挂特效字幕、多音轨切换、画面缩放与截图功能。
                       DESC
  s.homepage         = 'https://github.com/yxgfcrp/fsplayer'
  s.license          = { :file => '../LICENSE' }
  s.author           = { 'yxgfcrp' => 'yxgfcrp@://github.com' }
  s.source           = { :path => '.' }
  s.source_files     = 'fsplayer_ios/Sources/fsplayer_ios/**/*'
  s.dependency 'Flutter'
  s.dependency 'FSPlayer'
  s.platform         = :ios, '13.0'

  # Flutter.framework does not contain a i386 slice.
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES', 'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386' }
  s.swift_version    = '5.0'
end
