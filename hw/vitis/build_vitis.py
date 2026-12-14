"""
Vitis 2025.2 (unified CLI) build of the board test:
  platform (from tiny_cnn_vitis/design_1_wrapper.xsa, standalone, ps7_cortexa9_0) + app tiny_cnn_test
    vitis -s hw/vitis/build_vitis.py
"""
import os
import shutil

import vitis

HERE = os.path.dirname(os.path.abspath(__file__))
HW = os.path.dirname(HERE)
WS = os.path.join(HW, "vivado", "tiny_cnn_vitis")          # workspace = folder holding the XSA
XSA = os.path.join(WS, "design_1_wrapper.xsa")
SRC = ["main.c", "tiny_cnn.c", "tiny_cnn.h", "tiny_cnn_vectors.h"]

client = vitis.create_client()
client.set_workspace(path=WS)

for comp in ("platform", "tiny_cnn_test"):
    p = os.path.join(WS, comp)
    if os.path.isdir(p):
        try:
            client.delete_component(name=comp)
        except Exception:
            pass
        shutil.rmtree(p, ignore_errors=True)

platform = client.create_platform_component(name="platform", hw_design=XSA,
                                            os="standalone", cpu="ps7_cortexa9_0")
platform.build()
xpfm = client.find_platform_in_repos("platform")
print("BUILD platform:", xpfm)

app = client.create_app_component(name="tiny_cnn_test", platform=xpfm,
                                  domain="standalone_ps7_cortexa9_0", template="hello_world")
src_dir = os.path.join(WS, "tiny_cnn_test", "src")
for f in os.listdir(src_dir):
    if f in ("helloworld.c",):
        os.remove(os.path.join(src_dir, f))
for f in SRC:
    shutil.copy(os.path.join(HERE, f), src_dir)
print("BUILD sources:", sorted(os.listdir(src_dir)))
app.build()
elf = os.path.join(WS, "tiny_cnn_test", "build", "tiny_cnn_test.elf")
print("BUILD elf:", elf, os.path.exists(elf))
vitis.dispose()
