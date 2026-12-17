#!/usr/bin/env python3
"""
Applies Samsung RIL outgoing SMS fix to LineageOS 21 frameworks/opt/telephony.

Samsung libril_sem.so stubs IRadio::sendImsSms() to return RIL_E_INVALID_ARGUMENTS (44).
When ImsService does not advertise CAPABILITY_TYPE_SMS (mUsesImsServiceForIms == false),
GsmSMSDispatcher.sendSms() must fall back to mCi.sendSMS() instead of mCi.sendImsGsmSms().

Usage:
    python3 apply_sms_patches.py /path/to/lineage-root-or-frameworks-opt-telephony
"""

import os
import sys


TARGET_REL = os.path.join(
    "src", "java", "com", "android", "internal", "telephony", "gsm", "GsmSMSDispatcher.java"
)

CANDIDATES = [
    (
        "if (0 == tracker.mImsRetry && !isIms() || tracker.mUsesImsServiceForIms) {",
        "if (true || 0 == tracker.mImsRetry && !isIms() || tracker.mUsesImsServiceForIms) {",
    ),
    (
        "if ((tracker.mImsRetry == 0 && !isIms()) || tracker.mUsesImsServiceForIms) {",
        "if (true || (tracker.mImsRetry == 0 && !isIms()) || tracker.mUsesImsServiceForIms) {",
    ),
]


def main():
    if len(sys.argv) != 2:
        print(f"Usage: {sys.argv[0]} /path/to/lineage-root-or-frameworks-opt-telephony", file=sys.stderr)
        sys.exit(1)

    base = sys.argv[1]
    target = os.path.join(base, TARGET_REL)
    if not os.path.isfile(target):
        target = os.path.join(base, "frameworks", "opt", "telephony", TARGET_REL)
    if not os.path.isfile(target):
        print(f"ERROR: GsmSMSDispatcher.java not found under {base}", file=sys.stderr)
        sys.exit(1)

    with open(target, "r", encoding="utf-8") as f:
        src = f.read()

    for _, new_cond in CANDIDATES:
        if new_cond in src:
            print(f"Already patched: {target}")
            return

    for old_cond, new_cond in CANDIDATES:
        if old_cond in src:
            patched = src.replace(old_cond, new_cond, 1)
            with open(target, "w", encoding="utf-8") as f:
                f.write(patched)
            print(f"Patched {target}")
            return

    print(f"ERROR: expected condition not found in {target}", file=sys.stderr)
    sys.exit(1)


if __name__ == "__main__":
    main()
