from zoneinfo import ZoneInfo


TORONTO = ZoneInfo("America/Toronto")
# The episode scrapers for these stations store broadcast times as Toronto wall time.
BROADCAST_ZONES = {
    "4zzz_episodes": "Australia/Brisbane",
    "bermudafunk_episodes": "Europe/Berlin",
    "cfrc_episodes": "America/Toronto",
    "cfru": "America/Toronto",
    "cjlo_episodes": "America/Toronto",
    "ckut": "America/Toronto",
    "kfai_episodes": "America/Chicago",
    "kgnu_episodes": "America/Denver",
    "kool_episodes": "Europe/London",
    "kzsu_episodes": "America/Los_Angeles",
    "lyl_episodes": "Europe/Paris",
    "radiox_episodes": "Europe/Berlin",
    "rdl_episodes": "Europe/Berlin",
    "rinse_episodes": "Europe/London",
    "rinse_france_episodes": "Europe/Paris",
    "swu_episodes": "Europe/London",
    "threed_episodes": "Australia/Adelaide",
    "wcbn_episodes": "America/Detroit",
    "wmbr_episodes": "America/New_York",
    "wwoz_episodes": "America/Chicago",
    "wzbc_episodes": "America/New_York",
}


def broadcast_calendar(spider_name, episode_date):
    if spider_name in {"ckdu_episodes", "uchile_episodes"}:
        return episode_date.date(), None
    zone = BROADCAST_ZONES.get(spider_name)
    if zone:
        local = episode_date.replace(tzinfo=TORONTO).astimezone(ZoneInfo(zone))
        return local.date(), local.time()
    return None, None
