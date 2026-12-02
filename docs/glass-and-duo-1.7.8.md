# 1.7.8 玻璃菜单与 Duo 外形修正

Duo 图标参考 Apple 官方闭合正面图重新绘制：左侧直铰链边、右侧较大圆角、右上圆形摄像头。移除错误的对称圆角与右侧双层轮廓。资源仍为自行绘制的单色模板，不是官方图标。证据图片：https://www.apple.com/v/iphone-duo/f/images/overview/product-viewer/closed__3le61imm1w2e_large.jpg ，来源页面：https://www.apple.com/iphone-duo/ 。

菜单移除 72% 白色填充，使用透明 NSPanel 承载 NSGlassEffectView clear 样式，深色外观和少量黑色染色，圆角 22。旧系统回退 NSVisualEffectView hudWindow/behindWindow。此菜单玻璃使用公开 AppKit API；桌面 Widget 的内部背景样式实现保持不变。保留点击外部关闭、Esc 关闭、菜单栏再次点击切换、滚动与右键设备操作；设备菜单允许伸出主面板区域。

用户已确认 1.7.8 菜单是透明模糊。构建 1782 补充菜单栏切换与操作菜单事件处理；Release 编译与小组件检查通过。
