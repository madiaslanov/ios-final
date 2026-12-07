def T(ru, en, kz):
    return {"ru": ru, "en": en, "kz": kz}


def P(name, years, desc):
    return {"name": name, "years": years, "desc": desc}


def E(name, period, desc):
    return {"name": name, "period": period, "desc": desc}


def pack(title, intro, people, events):
    out = {}
    for lang in ("ru", "en", "kz"):
        out[lang] = {
            "region_name": title[lang],
            "main_text": intro[lang],
            "batyrs": [
                {
                    "name": person["name"][lang],
                    "years": person["years"] if isinstance(person["years"], str) else person["years"][lang],
                    "description": person["desc"][lang],
                    "image": None,
                }
                for person in people
            ],
            "historical_events": [
                {
                    "name": event["name"][lang],
                    "period": event["period"] if isinstance(event["period"], str) else event["period"][lang],
                    "description": event["desc"][lang],
                }
                for event in events
            ],
        }
    return out
