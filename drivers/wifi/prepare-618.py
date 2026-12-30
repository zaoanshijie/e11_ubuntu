#!/usr/bin/env python3
"""Adapt a clean disposable copy of 73e2a48/rtl8822cs for E11 Linux 6.18."""
from pathlib import Path
import sys
import re
src = Path(sys.argv[1]).resolve()
if src.name != 'rtl8822es' or 'CONFIG_RTL8822ES ?= m' not in (src/'Makefile').read_text():
    sys.exit('expected temporary rtl8822es build directory')
from hashlib import sha256
cfg = src / 'os_dep/linux/ioctl_cfg80211.c'
if cfg.is_symlink() or sha256(cfg.read_bytes()).hexdigest() != '85a3c4d4ee58f61c9f2abfe72f033ea6b3c4a560fc415e5699ef6a45b930e337':
    sys.exit('expected clean Cohen0415/rtl8822cs-driver 73e2a48')
text = cfg.read_text()
keys = ['add_key', 'get_key', 'del_key']
stations = ['get_station', 'add_station', 'del_station', 'change_station', 'dump_station']
for name in keys + stations + ['set_default_mgmt_key']:
    start = text.index('cfg80211_rtw_' + name + '(')
    end = text.index('\n{', start) + 2
    sig = text[start:end].replace('struct net_device *ndev', 'struct wireless_dev *e11_wdev')
    init = '\n\tstruct net_device *ndev = e11_wdev->netdev;\n\tif (!ndev) return -EOPNOTSUPP;'
    if name in keys:
        sig = sig.replace('bool pairwise', 'enum nl80211_key_type e11_type')
        init += '''
\tbool pairwise = e11_type == NL80211_KEYTYPE_PAIRWISE;
\tif (!pairwise && e11_type != NL80211_KEYTYPE_GROUP) return -EOPNOTSUPP;'''
    text = text[:start] + sig + init + text[end:]
for event in ['new_sta', 'del_sta']:
    text = text.replace('cfg80211_' + event + '(ndev,', 'cfg80211_' + event + '(ndev->ieee80211_ptr,')
for old, new in [
    ('set_wiphy_params(struct wiphy *wiphy, u32', 'set_wiphy_params(struct wiphy *wiphy, int radio_idx, u32'),
    ('enum nl80211_tx_power_setting type, int mbm)', 'int radio_idx, enum nl80211_tx_power_setting type, int mbm)'),
    ('\n\tint *dbm)\n{', '\n\tint radio_idx, unsigned int link_id, int *dbm)\n{'),
    ('set_monitor_channel(struct wiphy *wiphy\n', 'set_monitor_channel(struct wiphy *wiphy, struct net_device *monitor_dev\n'),
    ('struct cfg80211_beacon_data *info)\n{', 'struct cfg80211_ap_update *update)\n{\n\tstruct cfg80211_beacon_data *info = &update->beacon;'),
    # Linux supplies cookies by value. Preserve them through completion/cancellation.
    ('unsigned int duration, u64 *cookie)', 'unsigned int duration, u64 cookie, const u8 *rx_addr)'),
    ('\n\tu64 *cookie)', '\n\tu64 cookie)'),
    ('*cookie = ATOMIC_INC_RETURN(&prochinfo->ro_ch_cookie_gen);', '/* cfg80211 cookie */'),
    ('/* cookie generation */\n\t*cookie = pwdev_priv->mgmt_tx_cookie++;', '/* cfg80211 cookie */'),
]:
    if text.count(old) != 1:
        sys.exit('unexpected source: ' + old)
    text = text.replace(old, new)
for name in ['remain_on_channel', 'mgmt_tx']:
    start = text.index(' cfg80211_rtw_' + name + '(')
    end = text.index('\n}', start)
    text = text[:start] + text[start:end].replace('*cookie', 'cookie') + text[end:]
cfg.write_text(text)
for p in src.rglob('*'):
    if not p.is_file() or p.is_symlink() or (p.name != 'Makefile' and p.suffix not in ('.mk','.c','.h')):
        continue
    old = p.read_bytes()
    new = old
    if p.name == 'Makefile' or p.suffix == '.mk':
        new = new.replace(b'EXTRA_CFLAGS', b'ccflags-y')
    else:
        new = re.sub(rb'\bhmac_sha256\b', b'rtw_hmac_sha256',new)
        new = new.replace(b'from_timer(ptimer, in_timer, timer)', b'container_of(in_timer, _timer, timer)')
        new = re.sub(rb'\bdel_timer(_sync)?\(', rb'timer_delete\1(', new)
        new = re.sub(rb'\bstrlcpy\(', b'strscpy(',new)
    if new != old:
        p.write_bytes(new)
