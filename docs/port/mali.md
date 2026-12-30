# Mali-G52 r1｜Panfrost

**问题与依据**：旧屏损坏，桌面无法验证；仅有 renderD128 不能排除软件渲染。见 [EGL/GLES 测试](../../scripts/test-mali-lab.py)，以 Mesa 渲染器名、像素和 panfrost-job 中断三项判定。

**复测**：9bf9434，普通用户需 render 权限、libEGL.so.1、libGLESv2.so.2。`python3 scripts/test-mali-lab.py` 使用无屏 EGL pbuffer，左右红绿各 32×64。旧机 Mesa 25.2.8、OpenGL ES 3.1、Panfrost，4096 像素一致，中断 +4，结束后 suspended。

**限制与后续**：清屏回读不是着色器、Vulkan、桌面性能或 DSI 实测。先加纹理和着色器负载，再记录温升、频率与休眠恢复；若出现 llvmpipe，先查 render 权限和 Mesa DRI 模块。
