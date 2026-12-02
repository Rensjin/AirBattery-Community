# 设备兼容性核查（2026-11-28）

兼容性取决于设备暴露的电量协议、权限及配对状态，不能根据蓝牙可连接或型号
图标判断已支持。没有 Ultra 4、iPhone Duo 或第三方键鼠实机验收记录。

| 设备/协议 | 当前读取路径 | 结论与条件 |
| --- | --- | --- |
| 本机 Mac | IOKit 内置电池 | 已实测，与系统读数一致 |
| iPhone（包括新型号） | libimobiledevice 的 ideviceinfo，通过 USB 或网络配对 | 源码按 DeviceClass/ProductType 动态处理，无旧型号白名单；需设备信任及可用配对，新系统需实测 |
| Apple Watch（包括 Ultra 4） | 经配对 iPhone 运行 comptest 读取 Watch 数据 | 没有 Ultra 型号限制；依赖 iPhone 连接及其与 Watch 的配对；不是独立扫描任何附近 Watch |
| 标准 BLE 键鼠/其他 BLE 外设 | GATT Battery Service 180F / Battery Level 2A19 | 开启 Discover more BLE devices；需设备可连接、允许读取或通知，并暴露标准服务 |
| 传统蓝牙 HID 键鼠 | macOS 蓝牙日志；部分 IOKit HID 电量属性 | 开启 Discover more BT devices；只有系统实际收到并暴露电量时才可能读取，更新可能依赖重连/唤醒 |
| 接收器/厂商私有协议键鼠 | 无完整通用适配 | 无法保证；源码中的部分 HID++ 调用仍为注释，不能宣称支持所有 Logitech 或其他品牌型号 |
| 不提供电量协议的蓝牙设备 | 无 | 仅能连接蓝牙并不能推算可信的电量百分比 |

## 本次修正

- 标准 BLE 探测不再要求广播包含厂商数据，Apple 厂商标识改为完整 company ID 判断。
- 去重正在请求的 GATT 连接；连接失败或断开后清理，12 秒后释放本应用的连接请求。
- 仅读取支持 read 的特征，只有 notify 的特征改用通知。
- 电量值必须恰好一个字节且在 0–100 范围，空包/非法值忽略。
- 标准 Battery Level 没有充电状态，不再把百分比上升猜测成“正在充电”。
- iPhone/Watch 电量输出解析移除强制解包，字段缺失或数值异常时忽略该次读数，
  允许输出字段前后空格，不将格式变化转为进程崩溃。

## 限制

随包工具报告 `ideviceinfo 1.3.0-210-g73b6fd1`，本次没有替换二进制依赖。
新版 iOS/watchOS 可能改变配对或服务访问方式，因此“协议路径存在”不等于
“已通过新型号测试”。Watch 和 iPhone Duo 暂标为待实机验证。

BLE/HID 修正通过应用构建检查，尚未以第三方实物验证扫描、连接和电量更新。
BLE 扩展扫描仍需用户在现有设置中开启，本次未自动更改这些设置。

## 官方资料

- Apple Watch Ultra 4：https://www.apple.com/apple-watch-ultra-4/
- iPhone Duo：https://www.apple.com/iphone-duo/
- Bluetooth SIG Battery Service：https://www.bluetooth.com/specifications/specs/battery-service/
- Bluetooth Assigned Numbers：https://www.bluetooth.com/wp-content/uploads/Files/Specification/HTML/Assigned_Numbers/out/en/index-en.html

以上资料确认产品及标准协议，并不构成 AirBattery 对具体设备的兼容性认证。
