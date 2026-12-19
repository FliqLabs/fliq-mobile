"""One-off: swaps Material Icons for the iPhone's Hugeicons names across lib/."""
import os, pathlib, re

M = {
 'check_rounded': 'checkmark', 'chevron_right_rounded': 'chevron.right', 'schedule_rounded': 'clock',
 'close_rounded': 'xmark', 'add_rounded': 'plus', 'copy_rounded': 'doc.on.doc', 'smartphone_rounded': 'iphone',
 'priority_high_rounded': 'exclamationmark', 'person_rounded': 'person.fill', 'key_outlined': 'key',
 'ios_share_rounded': 'square.and.arrow.up', 'fingerprint_rounded': 'touchid', 'fingerprint': 'touchid',
 'check_circle_outline_rounded': 'checkmark.circle', 'account_balance_outlined': 'building.columns',
 'verified_user_outlined': 'checkmark.shield', 'unfold_more_rounded': 'chevron.up.chevron.down',
 'swap_vert_rounded': 'arrow.up.arrow.down', 'search_rounded': 'magnifyingglass', 'replay_rounded': 'arrow.counterclockwise',
 'lock_outline_rounded': 'lock', 'link_rounded': 'link', 'link_off_rounded': 'link.slash',
 'history_rounded': 'clock.arrow.circlepath', 'error_outline_rounded': 'exclamationmark.circle',
 'check_circle_rounded': 'checkmark.circle.fill', 'cancel_rounded': 'xmark.circle.fill', 'arrow_upward_rounded': 'arrow.up',
 'arrow_forward_rounded': 'arrow.right', 'arrow_downward_rounded': 'arrow.down', 'wifi_off_rounded': 'wifi.exclamationmark',
 'warning_rounded': 'exclamationmark.triangle.fill', 'warning_amber_rounded': 'exclamationmark.triangle.fill',
 'visibility_outlined': 'eye', 'visibility_off_outlined': 'eye.slash', 'undo_rounded': 'arrow.uturn.backward',
 'timer_outlined': 'timer', 'sync_rounded': 'arrow.clockwise', 'swap_horiz_rounded': 'arrow.left.arrow.right',
 'show_chart_rounded': 'chart.line.uptrend.xyaxis', 'shield_outlined': 'checkmark.shield', 'settings_outlined': 'gear',
 'send_outlined': 'paperplane', 'restore_rounded': 'clock.arrow.circlepath', 'receipt_long_rounded': 'doc.text',
 'qr_code_rounded': 'qrcode', 'pie_chart_outline_rounded': 'chart.pie', 'photo_camera_outlined': 'camera',
 'person_outline_rounded': 'person', 'notes_rounded': 'text.alignleft', 'north_east_rounded': 'arrow.up.right',
 'manage_search_rounded': 'magnifyingglass', 'logout_rounded': 'rectangle.portrait.and.arrow.right', 'lock_rounded': 'lock',
 'lock_reset_rounded': 'lock', 'light_mode_outlined': 'sun.max', 'dark_mode_outlined': 'moon',
 'brightness_auto_outlined': 'circle.lefthalf.filled', 'keyboard_arrow_down_rounded': 'chevron.down', 'key_rounded': 'key',
 'image_outlined': 'photo', 'hourglass_top_rounded': 'hourglass', 'home_outlined': 'house.fill',
 'help_outline_rounded': 'questionmark.circle', 'face_retouching_natural': 'faceid', 'delete_outline_rounded': 'trash',
 'content_paste_rounded': 'doc.on.clipboard', 'arrow_circle_down_rounded': 'arrow.down.circle',
 'arrow_circle_down_outlined': 'arrow.down.circle', 'account_balance_wallet_rounded': 'wallet.bifold',
 'account_balance_wallet_outlined': 'wallet.bifold',
}
lib = pathlib.Path('lib')
icon_file = lib / 'core/widgets/fliq_icon.dart'
for f in lib.rglob('*.dart'):
    s = f.read_text()
    if 'Icons.' not in s:
        continue
    def name(m):
        k = m.group(1)
        if k not in M:
            raise SystemExit(f'unmapped {k} in {f}')
        return M[k]
    s = re.sub(r"\bIcon\(\s*Icons\.([A-Za-z0-9_]+)", lambda m: f"FliqIcon('{name(m)}'", s)
    s = re.sub(r"\bIcons\.([A-Za-z0-9_]+)", lambda m: f"'{name(m)}'", s)
    if 'FliqIcon(' in s and 'fliq_icon.dart' not in s:
        rel = os.path.relpath(icon_file, f.parent)
        s = s.replace("import 'package:flutter/material.dart';", f"import 'package:flutter/material.dart';\n\nimport '{rel}';", 1)
    f.write_text(s)
