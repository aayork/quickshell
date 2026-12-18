# atk-control (AUR, /usr/share/atk-control) with the mice it does not know yet
# added. Imported by bin/atk (atkctl as is) and bin/mouse (the launcher's
# mouse: panel).
#
# atk-control keys a mouse on the CID/MID it reports and keeps unknown ones
# read-only, because the DPI encoding depends on the sensor: guessed wrong,
# every value reads and writes five times off and read-back cannot tell.
# The entries below name the sensor so it decodes and writes properly. Its own
# files are left alone, so AUR updates keep working; drop an entry once
# atk-control ships it.

import os
import sys

ATK_HOME = "/usr/share/atk-control"
available = os.path.isdir(os.path.join(ATK_HOME, "atk_control"))

if available:
    sys.path.insert(0, ATK_HOME)
    from atk_control import devices

    LOCAL_MODELS = (
        # ATK Zero (Blazing Sky Zero): CID/MID 1,4, firmware 3.01, through the
        # 373b:11d8 8K dongle-H. PAW3950 Ultra per ATK's manual; decoded with
        # the step-50 table its stages read 2000-16000, under the Ultra table
        # 400/800/1600/3200 (the same 5x mix-up the A9 NB Ultra had). Polling
        # written and read back 2026-12-17.
        devices.Model(1, 4, "ATK Zero", "ATK", "PAW3950Ultra", 8000,
                      support=devices.SUPPORT_EXPERIMENTAL),
    )

    for model in LOCAL_MODELS:
        devices.MODEL_BY_CIDMID.setdefault((model.cid, model.mid), model)
