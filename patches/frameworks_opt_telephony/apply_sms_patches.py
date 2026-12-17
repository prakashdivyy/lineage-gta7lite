#!/usr/bin/env python3
"""
Applies Samsung RIL outgoing SMS fix to LineageOS 21 frameworks/opt/telephony.

Samsung libril_sem.so stubs IRadio::sendImsSms() to return RIL_E_INVALID_ARGUMENTS (44).
When ImsService does not advertise CAPABILITY_TYPE_SMS (mUsesImsServiceForIms == false),
GsmSMSDispatcher.sendSms() must fall back to mCi.sendSMS() instead of mCi.sendImsGsmSms().

Usage:
    python3 apply_sms_patches.py /path/to/frameworks/opt/telephony
"""

import os
import sys


TARGET_REL = os.path.join(
    "src", "java", "com", "android", "internal", "telephony", "gsm", "GsmSMSDispatcher.java"
)

OLD_COND = "if ((tracker.mImsRetry == 0 && !isIms()) || tracker.mUsesImsServiceForIms) {"
NEW_COND = "if (true || (tracker.mImsRetry == 0 && !isIms()) || tracker.mUsesImsServiceForIms) {"


def main():
    if len(sys.argv) != 2:
        print(f"Usage: {sys.argv[0]} /path/to/frameworks/opt/telephony", file=sys.stderr)
        sys.exit(1)

    target = os.path.join(sys.argv[1], TARGET_REL)
    if not os.path.isfile(target):
        print(f"ERROR: {target} not found", file=sys.stderr)
        sys.exit(1)

    with open(target, "r", encoding="utf-8") as f:
        src = f.read()

    if NEW_COND in src:
        print(f"Already patched: {target}")
        return

    if OLD_COND not in src:
        print(f"ERROR: expected condition not found in {target}", file=sys.stderr)
        sys.exit(1)

    patched = src.replace(OLD_COND, NEW_COND, 1)
    with open(target, "w", encoding="utf-8") as f:
        f.write(patched)
    print(f"Patched {target}")


if __name__ == "__main__":
    main()
